-- Authoring data belongs to the place, never to the replaceable editor package or its
-- Fusion scope. Reuse the chunked codec and commit the manifest last.
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Storage = require(script.Parent.TextureCatalogStorage)
local StudioStorage = require(script.Parent.StudioStorage)
local PlaceStore: any =
    { FolderName = "UIParticleTextureLibrary", Path = StudioStorage.Path .. ".UIParticleTextureLibrary" }
PlaceStore.BackupFolderName = "UIParticleTextureLibraryBackups"
local MARKER = "UIParticleTextureCatalog"
type Stage = { [string]: { Text: string? } }
type Recovery = { Buckets: { string }, FromMemory: boolean?, Readable: number, Unavailable: number }

local function folder(create: boolean?): Instance?
    local host = StudioStorage.Root(create)
    local root = if host then host:FindFirstChild(PlaceStore.FolderName) else nil
    if root then
        assert(
            root:IsA("Folder") and root:GetAttribute(MARKER) == 1,
            PlaceStore.Path .. " is not a recognized texture catalog. Rename that instance before saving textures."
        )
    elseif create then
        root = Instance.new("Folder")
        root.Name = PlaceStore.FolderName
        root.Archivable = true
        root:SetAttribute(MARKER, 1)
        root.Parent = host
    end
    return root
end
local function writable()
    assert(not RunService:IsRunning(), "Save textures in Studio edit mode so they are kept when the place is saved.")
end
local function container(key: string, create: boolean): (Instance?, string?)
    local root = folder(create)
    if not root then
        return nil, nil
    end
    if create then
        root.Archivable = true
    end
    if key == Storage.KEY then
        return root, "Manifest"
    end
    if key == Storage.PreviousKey then
        return root, "PreviousManifest"
    end
    assert(key:sub(1, #Storage.KEY + 3) == Storage.KEY .. "_c_", "Invalid texture catalog key")
    local chunks = root:FindFirstChild("Chunks")
    if chunks then
        assert(chunks:IsA("Folder"), "Invalid texture catalog Chunks folder")
    elseif create then
        chunks = Instance.new("Folder")
        chunks.Name = "Chunks"
        chunks.Archivable = true
        chunks.Parent = root
    end
    if chunks and create then
        chunks.Archivable = true
    end
    return chunks, key
end
local adapter = {}
function adapter:GetSetting(key: string): string?
    local parent, name = container(key, false)
    local value = if parent then parent:FindFirstChild(name :: string) else nil
    if not value then
        return nil
    end
    assert(value:IsA("StringValue"), "Invalid texture catalog value: " .. (name :: string))
    return value.Value
end
function adapter:SetSetting(key: string, text: string?)
    writable()
    local parent, name = container(key, text ~= nil)
    if not parent then
        return
    end
    local value = parent:FindFirstChild(name :: string)
    if value then
        assert(value:IsA("StringValue"), "Invalid texture catalog value: " .. (name :: string))
    end
    if text == nil then
        if value then
            value.Parent = nil
        end
        return
    end -- Preserve identity for native redo.
    assert(type(text) == "string", "Invalid texture catalog data")
    if value then
        value.Archivable = true
        (value :: StringValue).Value = text
    else
        value = Instance.new("StringValue")
        value.Name = name :: string
        value.Archivable = true
        value.Value = text
        value.Parent = parent
    end
end

-- Recovery is only committed by an explicit catalog edit/import. Keep the complete
-- damaged folder (or every readable legacy chunk) outside the editor.
local function backup(pluginObject: Plugin?, raw: string, recovery: Recovery, check: (() -> ())?): string
    local host = StudioStorage.Root(true) :: Folder
    local backups = host:FindFirstChild(PlaceStore.BackupFolderName)
    if backups then
        assert(
            backups:IsA("Folder") and backups:GetAttribute(MARKER) == 1,
            "The texture backup folder is not recognized; rename it before repairing the catalog"
        )
    else
        backups = Instance.new("Folder")
        backups.Name = PlaceStore.BackupFolderName
        backups.Archivable = true
        backups:SetAttribute(MARKER, 1)
        backups.Parent = host
    end
    local saved
    if not pluginObject then
        local original = assert(folder(false), "Texture catalog disappeared during recovery")
        -- Copy values explicitly so Archivable=false on a damaged chunk cannot silently
        -- omit it from the backup.
        saved = Instance.new("Folder")
        local function copy(parent: Instance, target: Instance)
            for _, node in parent:GetChildren() do
                assert(
                    node:IsA("Folder") or node:IsA("StringValue"),
                    "Unexpected Instance in texture catalog; original left unchanged"
                )
                local clone = Instance.new(node.ClassName)
                clone.Name = node.Name
                clone.Archivable = true
                if node:IsA("StringValue") then
                    (clone :: StringValue).Value = node.Value
                end
                clone.Parent = target
                if node:IsA("Folder") then
                    copy(node, clone)
                end
                if check then
                    (check :: () -> ())()
                end
            end
        end
        local ok, err = pcall(copy, original, saved)
        if not ok then
            saved:Destroy()
            error(err, 0)
        end
    else
        saved = Instance.new("Folder")
        local function value(parent, name, text)
            local part = Instance.new("StringValue")
            part.Name = name
            part.Archivable = true
            part.Value = text
            part.Parent = parent
        end
        local ok, err = pcall(function()
            value(saved, "Manifest", raw)
            local chunks = Instance.new("Folder")
            chunks.Name = "Chunks"
            chunks.Archivable = true
            chunks.Parent = saved
            local manifest = HttpService:JSONDecode(raw)
            for _, reference in manifest.Buckets do
                for _, key in reference.Keys do
                    local text = pluginObject:GetSetting(key)
                    if text == nil then
                        text = pluginObject:GetSetting(key)
                    end
                    if type(text) == "string" then
                        value(chunks, key, text)
                    end
                    if check then
                        (check :: () -> ())()
                    end
                end
            end
        end)
        if not ok then
            saved:Destroy()
            error(err, 0)
        end
    end
    saved.Name = "Recovery_" .. HttpService:GenerateGUID(false)
    saved.Archivable = true
    saved:SetAttribute(MARKER, 1)
    saved:SetAttribute("ReadableEntries", recovery.Readable)
    saved:SetAttribute("UnavailableEntries", recovery.Unavailable)
    saved:SetAttribute("Source", if pluginObject then "Legacy plugin settings" else PlaceStore.Path)
    saved.Parent = backups
    return saved:GetFullName()
end

function PlaceStore.new(pluginObject)
    -- Encode/yield in memory first. Only the short, synchronous commit touches the
    -- DataModel, so Studio never sees half an import or records editor UI.
    local pending: Stage? = nil
    local order: { string }? = nil
    local staged = {}
    function staged:GetSetting(key: string): string?
        local item = pending and pending[key]
        if item then
            return item.Text
        end
        return adapter:GetSetting(key)
    end
    function staged:SetSetting(key: string, text: string?)
        assert(pending, "Texture writes must be staged")
        if not pending[key] then
            local keys = order :: { string }
            keys[#keys + 1] = key
        end
        pending[key] = { Text = text }
    end
    local place = Storage.new(staged, ServerStorage, true)
    local function commit(records, changed, base, check, progress, rebuild)
        assert(not pending, "Another texture edit is being prepared")
        local changes: Stage, keys: { string } = {}, {}
        pending = changes
        order = keys
        local ok, raw = pcall(function()
            return place:Write(records, changed, base, check, progress, rebuild)
        end)
        pending = nil
        order = nil
        if not ok then
            place:Destroy()
            error(raw, 0)
        end
        local service = game:GetService("ChangeHistoryService")
        local recording = nil
        local originals: Stage = {}
        local applied, err = pcall(function()
            assert(
                adapter:GetSetting(Storage.KEY) == base,
                "Texture catalog changed during preparation. Retry the import or save."
            )
            for _, key in keys do
                originals[key] = { Text = adapter:GetSetting(key) }
            end
            if pluginObject and service.OnUndo then
                recording =
                    service:TryBeginRecording("ParticleStudioTextureCatalog", "Particle Studio: Edit texture catalog")
                assert(
                    recording,
                    "Studio could not start a texture undo recording. Finish the current Studio action and try again."
                )
            end
            -- No yields, progress callbacks, refreshes or GUI mutations here.
            for _, key in keys do
                adapter:SetSetting(key, changes[key].Text)
            end
            assert(adapter:GetSetting(Storage.KEY) == raw, "Texture catalog commit could not be verified")
            if recording then
                service:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
                recording = nil
            end
        end)
        if not applied then
            if recording then
                pcall(function()
                    service:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
                end)
            elseif not pluginObject then
                for i = #keys, 1, -1 do
                    local key = keys[i]
                    if originals[key] then
                        pcall(adapter.SetSetting, adapter, key, originals[key].Text)
                    end
                end
            end
            place:Destroy()
            error(err, 0)
        end
        return raw
    end
    local legacy = if pluginObject then Storage.new(pluginObject) else nil
    local api: any = { HasPendingMigration = false, HasPendingRepair = false }
    local legacyToken = nil
    function api:Revision()
        return adapter:GetSetting(Storage.KEY)
    end
    function api:Read(check)
        -- A committed place catalog always wins, including an intentionally empty one.
        local records, raw, recovery = place:Read(check, true)
        self.HasPendingMigration = false
        legacyToken = nil
        if raw == nil and legacy and not self.HistoryRestoring then
            records, raw, recovery = legacy:Read(check, true)
            legacyToken = raw
            self.HasPendingMigration = raw ~= nil
        end
        self.Recovery = recovery
        self.HasPendingRepair = recovery ~= nil
        local root = folder(false)
        self.Warning = if recovery and recovery.FromMemory
            then "Saved texture batches are missing, but their settings are still available in this editor. Import or save to back up and repair the catalog before closing the story."
            elseif recovery then tostring(recovery.Unavailable)
                .. " saved texture entries are in unreadable batches. Import your VFX folders to rebuild them. Readable entries are kept and the original catalog is backed up before repair. Missing manual setups may need to be entered again."
            else if root then root:GetAttribute("RecoveryNotice") else nil
        return records, raw
    end
    function api:Migrate(records, expected, check)
        if not self.HasPendingMigration or self.HasPendingRepair or RunService:IsRunning() then
            return expected
        end
        assert(
            expected == legacyToken and pluginObject:GetSetting(Storage.KEY) == expected,
            "Texture catalog changed while migrating. Retry Refresh."
        )
        local changed = {}
        for id in records do
            changed[id] = true
        end
        local function progress(index, total)
            if index == total then
                assert(
                    pluginObject:GetSetting(Storage.KEY) == expected,
                    "Texture catalog changed while migrating. Retry Refresh."
                )
            end
        end
        -- The caller validates old records first. Plugin settings remain untouched.
        local raw = commit(records, changed, nil, check, progress)
        self.HasPendingMigration = false
        legacyToken = nil
        return raw
    end
    function api:Write(records, changed, base, check, progress)
        writable()
        if not self.HasPendingRepair then
            return commit(records, changed, base, check, progress)
        end
        local fromLegacy = self.HasPendingMigration
        local function unchanged()
            assert(
                (if fromLegacy then pluginObject:GetSetting(Storage.KEY) else adapter:GetSetting(Storage.KEY)) == base,
                "Texture catalog changed during recovery. Retry Refresh."
            )
        end
        unchanged()
        if check then
            check()
        end
        local path = backup(if fromLegacy then pluginObject else nil, base, self.Recovery, check)
        local function guardedCheck()
            if check then
                check()
            end
            unchanged()
        end
        -- Rebuild all buckets; never publish references to an unreadable batch.
        local raw = commit(records, changed, if fromLegacy then nil else base, guardedCheck, progress, true)
        self.Warning = "Repaired catalog; original saved in "
            .. path
            .. (
                if (self.Recovery :: Recovery).Unavailable == 0
                    then ". All entries were recovered from this editor."
                    else ". "
                        .. (self.Recovery :: Recovery).Unavailable
                        .. " old entries were unreadable. Reimport restores sources; missing manual setups may need to be entered again."
            )
        local root = folder(false) :: Instance
        root:SetAttribute("RecoveryNotice", self.Warning)
        self.HasPendingRepair = false
        self.HasPendingMigration = false
        self.Recovery = nil
        legacyToken = nil
        return raw
    end
    function api:HistoryChanged()
        self.HistoryRestoring = true
        place:Destroy()
    end
    function api:Destroy()
        place:Destroy()
        if legacy then
            legacy:Destroy()
        end
        -- Do not destroy Instances: these are saved place data.
    end
    return api
end
return PlaceStore
