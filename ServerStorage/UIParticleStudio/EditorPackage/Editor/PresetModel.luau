-- Project history plus a selected-layer Config lens for all parameter editors.
local S = require(script.Parent.Schema)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local Http = game:GetService("HttpService")
local Model = {}
Model.__index = Model
type Config = { [string]: unknown }
export type Layer = { Config: Config, Enabled: boolean?, Id: string, Name: string? }
export type Project = {
    CanvasSize: Vector2?,
    Clip: boolean?,
    Editor: { [string]: unknown }?,
    Layers: { Layer },
    Version: number?,
    [string]: unknown
}
type Snapshot = {
    Context: unknown,
    DocumentId: string?,
    Name: string?,
    Project: Project,
    SelectedId: string?,
    SelectedIds: { string }?,
    SelectionAnchor: string?
}
type History = {
    Record: (History, Snapshot, Snapshot, string) -> (),
    Redo: (History) -> (),
    Undo: (History) -> ()
}
type Common = { Mixed: boolean, Value: unknown }
export type Class = typeof(setmetatable(
    {} :: {
        Changed: (Project, string?) -> (),
        CommonCache: { [string]: Common }?,
        CommonProject: Project?,
        CommonSelection: { [string]: boolean }?,
        Config: Config,
        Context: unknown,
        DocumentId: string,
        History: History?,
        Locks: { [string]: boolean },
        Name: string,
        Project: Project,
        RedoStack: { Snapshot },
        SelectedId: string?,
        SelectedIds: { [string]: boolean },
        SelectionAnchor: string?,
        Transaction: Snapshot?,
        UndoStack: { Snapshot }
    },
    Model
))
function Model.new(
    config: unknown,
    changed: (Project, string?) -> (),
    name: string?,
    context: unknown,
    documentId: string?
): Class
    local project: Project = S.WithPreview(config)
    local self: Class = setmetatable({
        Project = project,
        Changed = changed,
        UndoStack = {},
        RedoStack = {},
        Transaction = nil,
        Locks = {},
        Name = name or "Untitled",
        Context = S.Clone(context),
        DocumentId = documentId or Http:GenerateGUID(false)
    }, Model) :: Class
    self.SelectedId = project.Layers[1].Id
    self.SelectedIds = { [self.SelectedId :: string] = true }
    self.SelectionAnchor = self.SelectedId
    self.Config = project.Layers[1].Config
    return self
end
function Model.Selected(self: Class): (Layer?, number?)
    for index, layer in self.Project.Layers do
        if layer.Id == self.SelectedId then
            return layer, index
        end
    end
    return nil, nil
end
function Model.SelectionList(self: Class): { string }
    local result = {}
    for _, layer in self.Project.Layers do
        if self.SelectedIds[layer.Id] then
            result[#result + 1] = layer.Id
        end
    end
    return result
end
function Model.SelectedLayers(self: Class): { Layer }
    local result = {}
    for _, layer in self.Project.Layers do
        if self.SelectedIds[layer.Id] then
            result[#result + 1] = layer
        end
    end
    return result
end
function Model.SelectionCount(self: Class): number
    local count = 0
    for _ in self.SelectedIds do
        count += 1
    end
    return count
end
function Model.IsLocked(self: Class): boolean
    if not self.SelectedId then
        return true
    end
    for id in self.SelectedIds do
        if self.Locks[id] then
            return true
        end
    end
    return false
end
function Model.AssertEditable(self: Class)
    assert(self.SelectedId, "Select a layer to edit its properties")
    assert(not self:IsLocked(), "Unlock the selected layers before editing their properties")
end
function Model.Common(self: Class, path: string, component: string?): (unknown, boolean)
    if self.CommonProject ~= self.Project or self.CommonSelection ~= self.SelectedIds then
        self.CommonProject = self.Project
        self.CommonSelection = self.SelectedIds
        self.CommonCache = {}
    end
    local cache = self.CommonCache :: { [string]: Common }
    local key = path .. "/" .. (component or "")
    local result = cache[key]
    if not result then
        local value = S.Component(S.Get(self.Config, path), component)
        local mixed = false
        for _, layer in self.Project.Layers do
            if self.SelectedIds[layer.Id] and not S.Equal(value, S.Component(S.Get(layer.Config, path), component)) then
                mixed = true
                break
            end
        end
        result = { Value = value, Mixed = mixed }
        cache[key] = result
    end
    return result.Value, result.Mixed
end
function Model.IsMixed(self: Class, path: string, component: string?): boolean
    local _, mixed = self:Common(path, component)
    return mixed
end
function Model.UnusedReason(self: Class, path: string): string?
    if not self.SelectedId then
        return "Select one or more layers to edit properties."
    end
    local field = S.ByPath[path]
    for _, layer in self.Project.Layers do
        if self.SelectedIds[layer.Id] then
            if field and field.Group.Key and layer.Config[field.Group.Key] == nil then
                return "Add this group to every selected layer to edit its properties."
            end
            local reason = S.UnusedReason(layer.Config, path)
            if reason then
                return if self:SelectionCount() > 1 then "Not used by every selected layer. " .. reason else reason
            end
        end
    end
    return nil
end
function Model.Snapshot(self: Class): Snapshot
    return {
        Project = S.Clone(self.Project),
        SelectedId = self.SelectedId,
        SelectedIds = self:SelectionList(),
        SelectionAnchor = self.SelectionAnchor,
        Name = self.Name,
        Context = S.Clone(self.Context),
        DocumentId = self.DocumentId
    }
end
function Model.Restore(self: Class, snapshot: Snapshot, reason: string?)
    self.Project = S.AsProject(snapshot.Project)
    if snapshot.DocumentId and snapshot.DocumentId ~= self.DocumentId then
        self.Context = S.Clone(snapshot.Context)
    end
    self.DocumentId = snapshot.DocumentId or self.DocumentId
    self.Name = snapshot.Name or self.Name
    local wanted = {}
    for _, id in snapshot.SelectedIds or { snapshot.SelectedId or self.Project.Layers[1].Id } do
        wanted[id] = true
    end
    self.SelectedIds = {}
    self.SelectedId = nil
    for _, layer in self.Project.Layers do
        if wanted[layer.Id] then
            self.SelectedIds[layer.Id] = true
            self.SelectedId = layer.Id
        end
    end
    if snapshot.SelectedId and self.SelectedIds[snapshot.SelectedId] then
        self.SelectedId = snapshot.SelectedId
    end
    self.SelectionAnchor = snapshot.SelectionAnchor or self.SelectedId
    local layer = self:Selected()
    self.Config = if layer then layer.Config else {}
    self.Changed(self.Project, reason)
end
function Model.SetSelection(self: Class, ids: { string }, primary: string?, anchor: string?)
    self:Finish()
    local wanted = {}
    for _, id in ids do
        wanted[id] = true
    end
    local selected = {}
    local last = nil
    for _, layer in self.Project.Layers do
        if wanted[layer.Id] then
            selected[layer.Id] = true
            last = layer.Id
        end
    end
    primary = if primary and selected[primary] then primary else last
    if S.Equal(selected, self.SelectedIds) and primary == self.SelectedId then
        return
    end
    self.SelectedIds = selected
    self.SelectedId = primary
    self.SelectionAnchor = anchor or primary
    local layer = self:Selected()
    self.Config = if layer then layer.Config else {}
    self.Changed(self.Project, "selection")
end
function Model.Select(self: Class, id: string?)
    if id then
        self:SetSelection({ id }, id, id)
    else
        self:SetSelection({})
    end
end
function Model.SelectGesture(self: Class, id: string, control: boolean?, shift: boolean?)
    local index, anchorIndex = nil, nil
    for i, layer in self.Project.Layers do
        if layer.Id == id then
            index = i
        end
        if layer.Id == self.SelectionAnchor then
            anchorIndex = i
        end
    end
    assert(index, "Layer does not exist")
    local wanted = if control then table.clone(self.SelectedIds) else {}
    if shift then
        for i = math.min(anchorIndex or index, index), math.max(anchorIndex or index, index) do
            wanted[self.Project.Layers[i].Id] = true
        end
    elseif control and wanted[id] then
        wanted[id] = nil
    else
        wanted[id] = true
    end
    local ids = {}
    for key in wanted do
        ids[#ids + 1] = key
    end
    self:SetSelection(ids, if wanted[id] then id else nil, if shift then self.SelectionAnchor or id else id)
end
function Model.Begin(self: Class)
    if not self.Transaction then
        self.Transaction = self:Snapshot()
    end
end
function Model.Push(self: Class, snapshot: Snapshot)
    table.insert(self.UndoStack, snapshot)
    if #self.UndoStack > 100 then
        table.remove(self.UndoStack, 1)
    end
    table.clear(self.RedoStack)
end
function Model.Finish(self: Class)
    if self.Transaction then
        local before = self.Transaction
        self.Transaction = nil
        if Serialize(before.Project) ~= Serialize(self.Project) then
            if self.History then
                local ok, err = pcall(function()
                    self.History:Record(before, self:Snapshot(), "Adjust particles")
                end)
                if not ok then
                    self:Restore(before, "cancel")
                    error(err, 0)
                end
            end
            self:Push(before)
        end
        self.Changed(self.Project, "history")
    end
end
function Model.ApplyProject(
    self: Class,
    project: Project,
    reason: string?,
    selected: (string | { string })?,
    label: string?
)
    project = S.AsProject(project)
    if Serialize(project) == Serialize(self.Project) then
        return
    end
    local before = self:Snapshot()
    local after = self:Snapshot()
    after.Project = S.Clone(project)
    if selected ~= nil then
        after.SelectedIds = if type(selected) == "table" then selected else { selected }
        after.SelectedId = (after.SelectedIds :: { string })[#(after.SelectedIds :: { string })]
        after.SelectionAnchor = after.SelectedId
    end
    if not self.Transaction then
        if self.History then
            self.History:Record(
                before,
                after,
                label or (if reason == "layers" then "Edit layers" else "Edit particles")
            )
        end
        self:Push(before)
    end
    self:Restore(after, reason or "edit")
end
-- Every bulk edit validates the complete result before one atomic history action.
function Model.Transform(self: Class, callback: (Config, Layer) -> Config, reason: string?, label: string?)
    self:AssertEditable()
    local project = S.Clone(self.Project)
    for _, layer in project.Layers do
        if self.SelectedIds[layer.Id] then
            layer.Config = callback(layer.Config, layer)
            S.Validate(layer.Config)
        end
    end
    self:ApplyProject(project, reason, nil, label)
end
function Model.Apply(self: Class, config: Config, reason: string?, label: string?)
    S.Validate(config)
    assert(not config.Layers, "Apply edits particle configs")
    local changes = {}
    local function diff(before, after, path)
        if S.Equal(before, after) then
            return
        end
        if typeof(before) == "table" and typeof(after) == "table" and #before == 0 and #after == 0 then
            local keys = {}
            for key in before do
                keys[key] = true
            end
            for key in after do
                keys[key] = true
            end
            for key in keys do
                diff(before[key], after[key], if path == "" then key else path .. "." .. key)
            end
        else
            changes[#changes + 1] = { Path = path, Value = after }
        end
    end
    diff(self.Config, config, "")
    self:Transform(function(current)
        for _, change in changes do
            current = S.Set(current, change.Path, change.Value)
        end
        return current
    end, reason, label)
end
function Model.Set(self: Class, path: string, value: unknown, reason: string?, label: string?)
    self:Transform(function(config)
        return S.Set(config, path, value)
    end, reason, label or path)
end
function Model.Update(
    self: Class,
    path: string,
    callback: (unknown, Config) -> unknown,
    reason: string?,
    label: string?
)
    self:Transform(function(config)
        return S.Set(config, path, callback(S.Get(config, path), config))
    end, reason, label or path)
end
function Model.SetComponent(self: Class, path: string, component: string, value: number | UDim)
    self:Update(path, function(current)
        local kind = typeof(current)
        if kind == "Vector2" then
            local vector = current :: Vector2
            return if component == "X"
                then Vector2.new(value :: number, vector.Y)
                else Vector2.new(vector.X, value :: number)
        end
        if kind == "UDim2" then
            local dimensions = current :: UDim2
            local x, y = dimensions.X, dimensions.Y
            if component == "X" then
                x = value :: UDim
            elseif component == "Y" then
                y = value :: UDim
            elseif component == "X.Scale" then
                x = UDim.new(value :: number, x.Offset)
            elseif component == "X.Offset" then
                x = UDim.new(x.Scale, value :: number)
            elseif component == "Y.Scale" then
                y = UDim.new(value :: number, y.Offset)
            else
                y = UDim.new(y.Scale, value :: number)
            end
            return UDim2.new(x.Scale, x.Offset, y.Scale, y.Offset)
        end
        local low: number, high: number =
            if kind == "NumberRange" then (current :: NumberRange).Min else current :: number,
            if kind == "NumberRange" then (current :: NumberRange).Max else current :: number
        if component == "Min" then
            low = value :: number
            high = math.max(high, value :: number)
        else
            high = value :: number
            low = math.min(low, value :: number)
        end
        return if low == high then low else NumberRange.new(low, high)
    end)
end
function Model.SetCanvasSize(self: Class, size: Vector2?)
    self:Set("CanvasSize", size, "canvas", if size then "Set layer design canvas" else "Unlock layer aspect ratio")
end
function Model.SetPreview(self: Class, key: string, value: unknown)
    assert(
        table.find(
            { "CanvasSize", "PreviewDuration", "BackgroundColor", "BackgroundTransparency", "Guides", "Grid" },
            key
        ),
        "Unknown project preview setting"
    )
    local project = S.WithPreview(self.Project)
    project.Editor[key] = value
    self:ApplyProject(project, "preview", nil, "Set project " .. key)
end
function Model.SetClip(self: Class, enabled: boolean)
    assert(type(enabled) == "boolean", "Project Clip must be boolean")
    local project = S.Clone(self.Project)
    project.Clip = enabled
    self:ApplyProject(project, "canvas", nil, if enabled then "Enable effect clipping" else "Disable effect clipping")
end
function Model.Load(self: Class, config: unknown, name: string?, context: unknown)
    self:Finish()
    local project = S.WithPreview(config)
    local snapshot: Snapshot = {
        Project = project,
        SelectedId = project.Layers[1].Id,
        SelectedIds = { project.Layers[1].Id },
        Name = name or self.Name,
        Context = S.Clone(context),
        DocumentId = Http:GenerateGUID(false)
    }
    if self.History then
        self.History:Record(self:Snapshot(), snapshot, "Open project")
        self:Push(self:Snapshot())
    else
        table.clear(self.UndoStack)
        table.clear(self.RedoStack)
    end
    self:Restore(snapshot, "load")
end
function Model.RenameProject(self: Class, name: string)
    name = name:match("^%s*(.-)%s*$") :: string
    if name == self.Name then
        return
    end
    local before = self:Snapshot()
    local after = self:Snapshot()
    after.Name = name
    if self.History then
        self.History:Record(before, after, "Rename project")
    end
    self:Push(before)
    self:Restore(after, "name")
end
function Model.RestoreNative(self: Class, snapshot: Snapshot, reason: string)
    self.Transaction = nil
    if reason == "undo" then
        table.insert(self.RedoStack, self:Snapshot())
        table.remove(self.UndoStack)
    else
        table.insert(self.UndoStack, self:Snapshot())
        table.remove(self.RedoStack)
    end
    if #self.UndoStack > 100 then
        table.remove(self.UndoStack, 1)
    end
    if #self.RedoStack > 100 then
        table.remove(self.RedoStack, 1)
    end
    self:Restore(snapshot, reason)
end
function Model.Undo(self: Class)
    self:Finish()
    if self.History then
        self.History:Undo()
        return
    end
    local snapshot = table.remove(self.UndoStack)
    if not snapshot then
        return
    end
    table.insert(self.RedoStack, self:Snapshot())
    self:Restore(snapshot, "undo")
end
function Model.Redo(self: Class)
    self:Finish()
    if self.History then
        self.History:Redo()
        return
    end
    local snapshot = table.remove(self.RedoStack)
    if not snapshot then
        return
    end
    table.insert(self.UndoStack, self:Snapshot())
    self:Restore(snapshot, "redo")
end
function Model.Add(self: Class, config: unknown, name: string?, label: string?)
    local incoming = S.AsProject(config)
    local project = S.Clone(self.Project)
    assert(#project.Layers + #incoming.Layers <= 32, "A project can contain at most 32 layers")
    local selected = {}
    for _, layer in incoming.Layers do
        layer.Id = Http:GenerateGUID(false)
        if #incoming.Layers == 1 and name then
            layer.Name = name
        end
        table.insert(project.Layers, layer)
        selected[#selected + 1] = layer.Id
    end
    self:ApplyProject(project, "layers", selected, label)
end
function Model.Duplicate(self: Class)
    local layers = S.Clone(self:SelectedLayers())
    assert(#layers > 0, "Select layers to duplicate")
    for _, layer in layers do
        local name: string = layer.Name or "Particles"
        while #name > 75 do
            name = name:sub(1, (utf8.offset(name, -1) or #name) - 1)
        end
        layer.Name = name .. " copy"
    end
    self:Add({ Version = 2, Layers = layers }, nil, "Duplicate layers")
end
function Model.Remove(self: Class)
    self:AssertEditable()
    assert(#self.Project.Layers > self:SelectionCount(), "Keep at least one layer in a project")
    local project = S.Clone(self.Project)
    for i = #project.Layers, 1, -1 do
        if self.SelectedIds[project.Layers[i].Id] then
            table.remove(project.Layers, i)
        end
    end
    self:ApplyProject(project, "layers", {}, "Delete layers")
end
function Model.Move(self: Class, delta: number)
    self:AssertEditable()
    local project = S.Clone(self.Project)
    local list = project.Layers
    if delta > 0 then
        for i = #list - 1, 1, -1 do
            if self.SelectedIds[list[i].Id] and not self.SelectedIds[list[i + 1].Id] then
                list[i], list[i + 1] = list[i + 1], list[i]
            end
        end
    else
        for i = 2, #list do
            if self.SelectedIds[list[i].Id] and not self.SelectedIds[list[i - 1].Id] then
                list[i], list[i - 1] = list[i - 1], list[i]
            end
        end
    end
    self:ApplyProject(project, "layers", nil, "Move layers")
end
-- beforeId is the next row in the front-to-back UI, or nil for the back.
function Model.Reorder(self: Class, id: string, beforeId: string?)
    self:AssertEditable()
    local moving = if self.SelectedIds[id] then self.SelectedIds else { [id] = true }
    assert(not self.Locks[id], "Unlock this layer before reordering it")
    if beforeId and moving[beforeId] then
        return
    end
    local project = S.Clone(self.Project)
    local layers, block = {}, {}
    for _, layer in project.Layers do
        table.insert(if moving[layer.Id] then block else layers, layer)
    end
    assert(#block > 0, "Layer does not exist")
    local target = 1
    if beforeId then
        local found = false
        for i, layer in layers do
            if layer.Id == beforeId then
                target = i + 1
                found = true
                break
            end
        end
        assert(found, "Drop target no longer exists")
    end
    for i, layer in block do
        table.insert(layers, target + i - 1, layer)
    end
    project.Layers = layers
    self:ApplyProject(project, "layers", nil, "Reorder layers")
end
function Model.Rename(self: Class, name: string)
    self:AssertEditable()
    name = name:match("^%s*(.-)%s*$") :: string
    assert(#name > 0 and #name <= 80, "Layer names require 1..80 characters")
    local project = S.Clone(self.Project)
    for _, layer in project.Layers do
        if self.SelectedIds[layer.Id] then
            layer.Name = name
        end
    end
    self:ApplyProject(project, "layers", nil, "Rename layers")
end
function Model.ToggleEnabled(self: Class)
    self:AssertEditable()
    local enabled = false
    for _, layer in self:SelectedLayers() do
        if layer.Enabled == false then
            enabled = true
        end
    end
    local project = S.Clone(self.Project)
    for _, layer in project.Layers do
        if self.SelectedIds[layer.Id] then
            layer.Enabled = enabled
        end
    end
    self:ApplyProject(project, "layers", nil, "Toggle layers")
end
return Model
