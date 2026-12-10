-- Studio can only record DataModel changes. One private ServerStorage attribute holds the
-- draft; all UI/render changes happen AFTER the recording closes. No live instances,
-- per-frame writes, or keyboard hooks.
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local Parse = require(script.Parent.DataParser)
local S = require(script.Parent.Schema)
local Model = require(script.Parent.PresetModel)
type Snapshot = {
    Context: unknown,
    DocumentId: string?,
    Name: string?,
    Project: Model.Project,
    SelectedId: string?,
    SelectedIds: { string }?,
    SelectionAnchor: string?
}
type PackedSnapshot = {
    Context: unknown,
    DocumentId: string?,
    Name: string?,
    ProjectSource: string,
    SelectedId: string?,
    SelectedIds: { string }?,
    SelectionAnchor: string?
}
type Envelope = { After: Snapshot, Before: Snapshot, Id: string, Previous: string }
type Reference = { Base: string, Key: string, Last: unknown }
type Session = { StudioHistory: Reference? }
export type Scope = typeof(require("./Dependencies").Fusion.scoped())
type DraftHistory = {
    Base: string,
    CanRedo: (DraftHistory) -> boolean,
    CanUndo: (DraftHistory) -> boolean,
    Key: string,
    Record: (DraftHistory, Snapshot, Snapshot, string?) -> (),
    Redo: (DraftHistory) -> (),
    Reference: (DraftHistory) -> Reference,
    Service: ChangeHistoryService,
    Undo: (DraftHistory) -> ()
}
type HistoryModel = {
    DocumentId: string,
    History: DraftHistory?,
    RestoreNative: (HistoryModel, Snapshot, string) -> (),
    SelectedId: string?,
    SelectedIds: { [string]: boolean },
    SelectionCount: (HistoryModel) -> number,
    Snapshot: (HistoryModel) -> Snapshot,
    Transaction: Snapshot?
}
type TextureApp = {
    Alive: boolean,
    Desktop: Instance,
    History: DraftHistory?,
    RestoringHistory: boolean?,
    Status: (TextureApp, string, boolean?) -> ()
}
type Hub = { End: (Hub, boolean?, boolean?) -> () }
type App = {
    Alive: boolean,
    CancelLayerRename: (() -> ())?,
    CloseDropdown: (App) -> (),
    CloseModal: (App) -> (),
    Desktop: Instance,
    HideTooltip: (App) -> (),
    Hub: Hub,
    ModalField: { Group: { Key: string? } }?,
    Model: HistoryModel,
    RestoringHistory: boolean?,
    Session: Session,
    Status: (App, string, boolean?) -> (),
    Touch: (App) -> ()
}
type TextureHistory = { Record: (TextureHistory, { [string]: unknown }, { [string]: unknown }, string) -> () }
type TextureEdit = { After: string, Before: string, Id: string, Texture: string }
local Http = game:GetService("HttpService")
local Host = game:GetService("ServerStorage")
local History = {}
local active: { [string]: boolean } = {}
local function pack(snapshot: Snapshot): PackedSnapshot
    return {
        Name = snapshot.Name,
        DocumentId = snapshot.DocumentId,
        SelectedId = snapshot.SelectedId,
        SelectedIds = snapshot.SelectedIds,
        SelectionAnchor = snapshot.SelectionAnchor,
        Context = snapshot.Context,
        ProjectSource = Serialize(snapshot.Project)
    }
end
local function unpackSnapshot(data: PackedSnapshot): Snapshot
    assert(
        type(data) == "table" and type(data.Name) == "string" and type(data.DocumentId) == "string",
        "Invalid Studio history document"
    )
    assert(
        (data.SelectedId == nil or type(data.SelectedId) == "string") and type(data.ProjectSource) == "string",
        "Invalid Studio history selection or project"
    )
    if data.SelectedIds ~= nil then
        assert(type(data.SelectedIds) == "table" and #data.SelectedIds <= 32, "Invalid Studio layer selection")
        for _, id in data.SelectedIds do
            assert(type(id) == "string", "Invalid selected layer")
        end
    end
    local project = Parse(data.ProjectSource)
    S.Validate(project)
    return {
        Name = data.Name,
        DocumentId = data.DocumentId,
        SelectedId = data.SelectedId,
        SelectedIds = data.SelectedIds,
        SelectionAnchor = data.SelectionAnchor,
        Context = data.Context,
        Project = project
    }
end
local function decode(source: string): Snapshot
    assert(type(source) == "string", "Invalid Studio history snapshot")
    return unpackSnapshot(Http:JSONDecode(source))
end
local function envelope(source: unknown): Envelope?
    if source == nil then
        return nil
    end
    local data = Http:JSONDecode(source :: string)
    assert(
        type(data) == "table" and type(data.Id) == "string" and type(data.Previous) == "string",
        "Invalid Studio history action"
    )
    data.Before = unpackSnapshot(data.Before)
    data.After = unpackSnapshot(data.After)
    return data
end
local function validReference(value: Reference?): boolean?
    return type(value) == "table"
        and type(value.Key) == "string"
        and value.Key:match("^ParticleStudioDraft_[%w_]+$")
        and type(value.Base) == "string"
end
function History.Resume(session: Session?): Snapshot?
    local reference = session and session.StudioHistory
    if not reference or not validReference(reference) or active[reference.Key] then
        return nil
    end
    if Host:GetAttribute(reference.Key) == reference.Last then
        return nil
    end
    -- Undoing the first edit removes the attribute; Base is that edit's input.
    local ok, snapshot = pcall(function()
        local current = envelope(Host:GetAttribute(reference.Key))
        local previous = envelope(reference.Last)
        -- The common single-undo case retains the exact pre-action selection, name and
        -- file context, including saves performed between draft edits.
        if previous and previous.Previous == (if current then current.Id else "base") then
            return previous.Before
        end
        return if current then current.After else decode(reference.Base)
    end)
    return if ok then snapshot else nil
end
function History.Attach(scope: Scope, app: App, pluginObject: Plugin?): DraftHistory?
    local service = game:GetService("ChangeHistoryService")
    if not pluginObject or game:GetService("RunService"):IsRunning() or not service.OnUndo or not service.OnRedo then
        return nil
    end
    local reference = app.Session.StudioHistory
    local key = if reference
            and validReference(reference)
            and not active[reference.Key]
        then reference.Key
        else "ParticleStudioDraft_" .. Http:GenerateGUID(false):gsub("%W", "")
    local base = if reference
            and validReference(reference)
            and key == reference.Key
        then reference.Base
        else Http:JSONEncode(pack(app.Model:Snapshot()))
    local last: unknown = Host:GetAttribute(key)
    local live = true
    local applying = false
    local recordingNow = false
    active[key] = true
    local self = { Key = key, Base = base, Service = service }
    function self.Reference(self: DraftHistory): Reference
        return { Key = key, Base = base, Last = last }
    end
    function self.Record(self: DraftHistory, before: Snapshot, after: Snapshot, label: string?): ()
        assert(live and not applying, "Studio history is unavailable during restoration")
        assert(
            Host:GetAttribute(key) == last,
            "This draft's Studio history changed in another editor. Reopen the story before editing."
        )
        local previous = if last then Http:JSONDecode(last :: string) else nil
        -- Parse each project separately on restore: wrapping two snapshots and linked
        -- file baselines must not halve the normal import size budget.
        local source = Http:JSONEncode({
            Id = Http:GenerateGUID(false),
            Previous = if previous then previous.Id else "base",
            Before = pack(before),
            After = pack(after)
        })
        local recording =
            service:TryBeginRecording("ParticleStudioEdit_" .. key, "Particle Studio: " .. (label or "Edit effect"))
        assert(recording, "Studio could not begin an undo recording. Finish the current Studio action and try again.")
        if last == nil then
            base = Http:JSONEncode(pack(before))
        end
        recordingNow = true
        local ok, err = pcall(function()
            Host:SetAttribute(key, source)
            service:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
        end)
        if not ok then
            pcall(function()
                service:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
            end)
            recordingNow = false
            error("Could not record the editor change: " .. tostring(err), 0)
        end
        recordingNow = false
        last = source
    end
    function self.CanUndo(self: DraftHistory): boolean
        local ok, value = pcall(service.GetCanUndo, service)
        return ok and value == true
    end
    function self.CanRedo(self: DraftHistory): boolean
        local ok, value = pcall(service.GetCanRedo, service)
        return ok and value == true
    end
    function self.Undo(self: DraftHistory): ()
        if self:CanUndo() then
            service:Undo()
        end
    end
    function self.Redo(self: DraftHistory): ()
        if self:CanRedo() then
            service:Redo()
        end
    end
    local function restore(reason)
        if not live or not app.Alive or applying then
            return
        end
        local source = Host:GetAttribute(key)
        if source ~= last then
            local ok, snapshot = pcall(function()
                local undone = if reason == "undo" then envelope(last) else nil
                if undone then
                    return undone.Before
                end
                local current = envelope(source)
                return if current then current.After else decode(base)
            end)
            if not ok then
                app:Status("Studio history contains an invalid draft: " .. tostring(snapshot), true)
                return
            end
            last = source
            app.RestoringHistory = true
            applying = true
            local restored, err = pcall(function()
                -- Cancel transient input, but keep the editor and its key selection,
                -- graph range and scroll position while the same target still exists.
                app.Model.Transaction = nil
                app.Hub:End(false, true)
                app:CloseDropdown()
                app:HideTooltip()
                local sameDocument = snapshot.DocumentId == app.Model.DocumentId
                local ids = snapshot.SelectedIds or { snapshot.SelectedId }
                local sameTarget = sameDocument
                    and snapshot.SelectedId == app.Model.SelectedId
                    and #ids == app.Model:SelectionCount()
                for _, id in ids do
                    if not app.Model.SelectedIds[id] then
                        sameTarget = false
                        break
                    end
                end
                local targetConfig = nil
                if sameTarget then
                    for _, layer in snapshot.Project.Layers do
                        if layer.Id == snapshot.SelectedId then
                            targetConfig = layer.Config
                            break
                        end
                    end
                end
                local group = app.ModalField and app.ModalField.Group.Key
                if group and sameTarget then
                    for _, layer in snapshot.Project.Layers do
                        if app.Model.SelectedIds[layer.Id] and layer.Config[group] == nil then
                            targetConfig = nil
                            break
                        end
                    end
                end
                if
                    not sameDocument
                    or (app.ModalField and (not targetConfig or (group and targetConfig[group] == nil)))
                then
                    app:CloseModal()
                end
                if app.CancelLayerRename then
                    app.CancelLayerRename()
                end
                for _, gui in app.Desktop:GetDescendants() do
                    if gui:IsA("TextBox") and gui:IsFocused() then
                        gui:ReleaseFocus()
                    end
                end
                app.Model:RestoreNative(snapshot, reason)
            end)
            applying = false
            app.RestoringHistory = false
            if not restored then
                app:Status("Could not restore Studio history: " .. tostring(err), true)
            end
        end
        app:Touch()
    end
    table.insert(
        scope,
        service.OnUndo:Connect(function()
            restore("undo")
        end)
    )
    table.insert(
        scope,
        service.OnRedo:Connect(function()
            restore("redo")
        end)
    )
    if service.OnRecordingFinished then
        table.insert(
            scope,
            service.OnRecordingFinished:Connect(function()
                if live and app.Alive and not recordingNow then
                    app:Touch()
                end
            end)
        )
    end
    table.insert(scope, function()
        live = false
        active[key] = nil
        app.Model.History = nil
        -- Keep the attribute for Studio's existing undo records and story reopen. There
        -- are no remaining listeners or retained app/scope references.
    end)
    app.Model.History = self
    return self
end
-- A second small draft channel records Texture Setup fields without touching particle
-- projects or writing the texture catalog on every keystroke.
function History.TrackTexture(
    scope: Scope,
    app: TextureApp,
    id: string,
    restore: ({ [string]: unknown }) -> ()
): TextureHistory?
    if not app.History then
        return nil
    end
    local key = app.History.Key .. "_Texture"
    local service = app.History.Service
    local last: unknown = Host:GetAttribute(key)
    local live = true
    local applying = false
    local function decodeEdit(source: unknown): TextureEdit?
        return if source then Http:JSONDecode(source :: string) else nil
    end
    local self = {}
    function self.Record(
        self: TextureHistory,
        before: { [string]: unknown },
        after: { [string]: unknown },
        label: string
    ): ()
        local beforeSource, afterSource = Serialize(before), Serialize(after)
        if beforeSource == afterSource then
            return
        end
        assert(
            live and not applying and Host:GetAttribute(key) == last,
            "Texture setup history changed; reopen Setup before editing"
        )
        local source =
            Http:JSONEncode({ Id = Http:GenerateGUID(false), Texture = id, Before = beforeSource, After = afterSource })
        local recording = service:TryBeginRecording("ParticleStudioTextureSetup", "Particle Studio: " .. label)
        assert(
            recording,
            "Studio could not begin a Texture Setup undo recording. Finish the current Studio action and retry."
        )
        local ok, err = pcall(function()
            Host:SetAttribute(key, source)
            service:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
        end)
        if not ok then
            pcall(function()
                service:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
            end)
            error(err, 0)
        end
        last = source
    end
    local function changed(undo)
        if not live or not app.Alive or applying then
            return
        end
        local source = Host:GetAttribute(key)
        if source == last then
            return
        end
        local previous = last
        last = source
        local ok, err = pcall(function()
            local edit = decodeEdit(if undo then previous else source)
            if not edit or edit.Texture ~= id then
                return
            end
            local state = Parse(if undo then edit.Before else edit.After)
            applying = true
            app.RestoringHistory = true
            for _, gui in app.Desktop:GetDescendants() do
                if gui:IsA("TextBox") and gui:IsFocused() then
                    gui:ReleaseFocus()
                end
            end
            restore(state)
        end)
        applying = false
        app.RestoringHistory = false
        if not ok then
            app:Status("Could not restore Texture Setup: " .. tostring(err), true)
        end
    end
    table.insert(
        scope,
        service.OnUndo:Connect(function()
            changed(true)
        end)
    )
    table.insert(
        scope,
        service.OnRedo:Connect(function()
            changed(false)
        end)
    )
    table.insert(scope, function()
        live = false
    end)
    return self
end
return History
