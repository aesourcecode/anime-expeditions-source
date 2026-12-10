-- Studio source I/O. Preset modules are parsed as data, never required here.
local S = require(script.Parent.Schema)
local Parse = require(script.Parent.DataParser)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local Scripts = game:GetService("ScriptEditorService")
local Http = game:GetService("HttpService")
local Storage = require(script.Parent.StudioStorage)
local Project: any = {}
export type Capture = {
    MasterKey: unknown,
    Module: ModuleScript,
    Name: string,
    Parent: Instance,
    Path: { string },
    RuntimeKey: unknown,
    Source: string
}
type Link = {
    Key: string,
    Kind: string,
    LoadedConfigSource: string?,
    Mirror: Capture?,
    MissingRuntime: boolean?,
    RuntimeKey: string?,
    Target: Capture
}
type CaptureSnapshot = { MasterKey: unknown, Path: { string }, RuntimeKey: unknown, Source: string }
type LinkSnapshot = {
    Key: string,
    Kind: string,
    Mirror: CaptureSnapshot?,
    MissingRuntime: boolean?,
    RuntimeKey: string?,
    Target: CaptureSnapshot,
    Version: number
}
type ListEntry = { Config: unknown, Key: string, Kind: string, Module: ModuleScript, Paired: boolean }
type Created = {
    InitialSource: string?,
    Instance: Instance,
    WrittenSource: string?
}
type Write = {
    Attributes: { [string]: string }?,
    Source: string,
    Target: Capture
}

function Project.SuggestKey(name: string): string
    local result = name:gsub("[^%w_/%-]", "_"):gsub("_+", "_"):gsub("/+", "/"):gsub("^/", ""):gsub("/$", "")
    return if result == "" then "ParticlePreset" else result:sub(1, 160)
end
function Project.Key(key: string): string
    assert(type(key) == "string", "Enter a config key")
    key = key:match("^%s*(.-)%s*$") :: string
    assert(#key > 0 and #key <= 160, "Config keys must be 1..160 characters")
    assert(
        not key:find("//", 1, true) and key:sub(1, 1) ~= "/" and key:sub(-1) ~= "/",
        "Separate config groups with a single /"
    )
    local count = 0
    for segment in key:gmatch("[^/]+") do
        assert(
            segment:match("^[%w_%- ]+$") and segment:match("%S"),
            "Config keys use letters, numbers, spaces, _ and -; use / for groups"
        )
        assert(segment == segment:match("^%s*(.-)%s*$"), "Remove spaces at the beginning/end of each group name")
        count += 1
    end
    assert(count <= 12, "Use at most 12 config path segments")
    return key
end
local function child(parent: Instance, name: string): Instance?
    local found: Instance? = nil
    for _, item in parent:GetChildren() do
        if item.Name == name then
            assert(not found, "Duplicate name in " .. parent:GetFullName() .. ": " .. name)
            found = item
        end
    end
    return found
end
function Project.MasterRoot()
    return Storage.Folder("UIParticleExports", false)
end
function Project.RuntimeRoot(required: boolean?): ModuleScript?
    local package = game:GetService("ReplicatedStorage"):FindFirstChild("FusionPackage")
    local components = package and package:FindFirstChild("Components")
    local folder = components and components:FindFirstChild("UIParticles")
    local root = folder and child(folder, "Configs")
    assert(
        not root or root:IsA("ModuleScript"),
        "FusionPackage.Components.UIParticles.Configs must be the Configs ModuleScript"
    )
    assert(
        root or not required,
        "Install the updated UIParticlesRuntime model, including its Configs ModuleScript, before using a config in game"
    )
    return root
end
local function locate(root: Instance?, key: string): ModuleScript?
    local current: Instance? = root
    if not current then
        return nil
    end
    local parts = string.split(key, "/")
    for i, name in parts do
        current = child(current, name)
        if not current then
            return nil
        end
        if i < #parts then
            assert(current:IsA("Folder"), "Config groups must be Folders: " .. name)
        end
    end
    assert((current :: Instance):IsA("ModuleScript"), "Config key is occupied by a non-ModuleScript: " .. key)
    return current :: ModuleScript
end
function Project.Find(kind: string, key: string): ModuleScript?
    return locate(if kind == "Master" then Project.MasterRoot() else Project.RuntimeRoot(false), Project.Key(key))
end
local function relative(module: Instance, root: Instance?): string?
    if not root then
        return nil
    end
    local parts: { string } = {}
    local current: Instance? = module
    while current and current ~= root do
        table.insert(parts, 1, current.Name)
        current = current.Parent
    end
    return if current == root then table.concat(parts, "/") else nil
end
local function pathOf(module: Instance): { string }
    local parts: { string } = {}
    local current: Instance? = module
    while current and current ~= game do
        table.insert(parts, 1, current.Name)
        current = current.Parent
    end
    return parts
end
local function source(module: ModuleScript?): string
    assert(
        module and module:IsA("ModuleScript") and module.Parent,
        "The linked config was removed. Load it again or save a new config."
    )
    return Scripts:GetEditorSource(module)
end
local function capture(module: ModuleScript): Capture
    return {
        Module = module,
        Parent = module.Parent :: Instance,
        Name = module.Name,
        Path = pathOf(module),
        Source = source(module),
        RuntimeKey = module:GetAttribute("ParticleStudioRuntimeKey"),
        MasterKey = module:GetAttribute("ParticleStudioMasterKey")
    }
end
local function configFrom(text: string)
    return S.Upgrade(S.Validate(Parse(text)))
end
function Project.Read(module: ModuleScript)
    local target = capture(module)
    local config = configFrom(target.Source)
    local masterKey = relative(module, Project.MasterRoot())
    local runtimeKey = relative(module, Project.RuntimeRoot(false))
    local kind = if masterKey then "Master" else if runtimeKey then "Runtime" else "Selected"
    local link: Link = {
        Kind = kind,
        Key = masterKey or runtimeKey or Project.SuggestKey(module.Name),
        Target = target,
        LoadedConfigSource = Serialize(config)
    }
    if masterKey then
        local key = module:GetAttribute("ParticleStudioRuntimeKey")
        if type(key) == "string" then
            local other = Project.Find("Runtime", key)
            link.RuntimeKey = key
            if other then
                assert(
                    other:GetAttribute("ParticleStudioMasterKey") == masterKey,
                    "The game copy is linked to a different master"
                )
                link.Mirror = capture(other)
            else
                link.MissingRuntime = true
            end
        end
    elseif runtimeKey then
        local key = module:GetAttribute("ParticleStudioMasterKey")
        if type(key) == "string" then
            local other = Project.Find("Master", key)
            if other and other:GetAttribute("ParticleStudioRuntimeKey") == runtimeKey then
                link.Kind = "Master"
                link.Key = key
                link.Target = capture(other)
                link.Mirror = target
                link.RuntimeKey = runtimeKey
            end
        end
    end
    return config, link
end
function Project.List(kind: string, includeConfig: boolean?)
    local root = if kind == "Master" then Project.MasterRoot() else Project.RuntimeRoot(false)
    local entries: { ListEntry } = {}
    local issues: { { Key: string, Message: string } } = {}
    local function visit(parent: Instance, prefix: string)
        local names = {}
        for _, item in parent:GetChildren() do
            if item:IsA("Folder") or item:IsA("ModuleScript") then
                assert(not names[item.Name], "Duplicate config name: " .. prefix .. item.Name)
                names[item.Name] = true
                if item:IsA("Folder") then
                    visit(item, prefix .. item.Name .. "/")
                else
                    local ok, config = pcall(function()
                        return configFrom(source(item))
                    end)
                    if ok then
                        table.insert(entries, {
                            Key = prefix .. item.Name,
                            Module = item,
                            Kind = kind,
                            Config = if includeConfig then config else nil,
                            Paired = item:GetAttribute(if kind == "Master"
                                then "ParticleStudioRuntimeKey"
                                else "ParticleStudioMasterKey") ~= nil
                        })
                    else
                        table.insert(issues, { Key = prefix .. item.Name, Message = tostring(config) })
                    end
                end
            end
        end
    end
    if root then
        visit(root, "")
    end
    table.sort(entries, function(a: ListEntry, b: ListEntry)
        return a.Key:lower() < b.Key:lower()
    end)
    return entries, issues
end

local function removeCreated(created: { Created }): { string }
    local errors = {}
    for i = #created, 1, -1 do
        local record = created[i]
        local item = record.Instance
        if item.Parent then
            local ok, why = pcall(function()
                if item:IsA("ModuleScript") then
                    local current = source(item)
                    assert(
                        (current == record.InitialSource or current == record.WrittenSource)
                            and #item:GetChildren() == 0,
                        "A newly created config was edited concurrently and was preserved: " .. item:GetFullName()
                    )
                    item:Destroy()
                elseif #item:GetChildren() == 0 then
                    item:Destroy()
                end
            end)
            if not ok then
                table.insert(errors, tostring(why))
            end
        end
    end
    return errors
end
local function make(class: "Folder" | "ModuleScript", name: string, parent: Instance, created: { Created }): Instance
    local item = Instance.new(class)
    item.Name = name
    item.Parent = parent
    table.insert(created, {
        Instance = item,
        InitialSource = if class == "ModuleScript" then source(item :: ModuleScript) else nil
    })
    return item
end
local function newMasterRoot(created: { Created }): Instance
    return Project.MasterRoot() or make("Folder", "UIParticleExports", Storage.Root(true) :: Folder, created)
end
local function newModule(root: Instance, key: string, created: { Created }): ModuleScript
    local parts = string.split(Project.Key(key), "/")
    local parent = root
    for i = 1, #parts - 1 do
        local name = parts[i]
        local folder = child(parent, name)
        assert(not folder or folder:IsA("Folder"), "Config group is not a Folder: " .. name)
        parent = folder or make("Folder", name, parent, created)
    end
    local name = parts[#parts]
    assert(
        not child(parent, name),
        "A config already exists at " .. key .. ". Load it through Project configs to update it, or choose a new key."
    )
    return make("ModuleScript", name, parent, created) :: ModuleScript
end
local function check(item: Capture)
    assert(
        item.Module.Parent == item.Parent and item.Module.Name == item.Name,
        "A linked config moved or was renamed. Reload it before saving."
    )
    assert(child(item.Parent, item.Name) == item.Module, "The linked config is no longer at its original path")
    assert(
        item.Module:GetAttribute("ParticleStudioRuntimeKey") == item.RuntimeKey
            and item.Module:GetAttribute("ParticleStudioMasterKey") == item.MasterKey,
        "The config's master/game link changed. Reload it before saving."
    )
    assert(
        source(item.Module) == item.Source,
        "Config changed outside this draft: " .. item.Module:GetFullName() .. ". Reload it before saving."
    )
end
local function writeAll(writes: { Write }, created: { Created })
    local completed: { Write } = {}
    local attributes: { { Module: ModuleScript, Name: string, Value: unknown, Written: string } } = {}
    local recording: string? = nil
    local history = game:GetService("ChangeHistoryService")
    local ok, err = pcall(function()
        for _, write in writes do
            check(write.Target)
        end
        pcall(function()
            recording = history:TryBeginRecording("ParticleStudioConfig", "Save particle config")
        end)
        for _, write in writes do
            local item = write.Target
            for _, record in created do
                if record.Instance == item.Module then
                    record.WrittenSource = write.Source
                end
            end
            Scripts:UpdateSourceAsync(item.Module, function(old)
                assert(
                    item.Module.Parent == item.Parent and item.Module.Name == item.Name,
                    "The config moved while saving"
                )
                assert(old == item.Source, "Config changed while saving: " .. item.Name .. ". Reload it before saving.")
                assert(
                    item.Module:GetAttribute("ParticleStudioRuntimeKey") == item.RuntimeKey
                        and item.Module:GetAttribute("ParticleStudioMasterKey") == item.MasterKey,
                    "The master/game link changed while saving"
                )
                return write.Source
            end)
            table.insert(completed, write)
            assert(source(item.Module) == write.Source, "Studio did not retain the requested source for " .. item.Name)
        end
        for _, write in writes do
            local module = write.Target.Module
            local attrs: { [string]: string } = table.clone(write.Attributes or {})
            attrs.ParticleStudioRevision = Http:GenerateGUID(false)
            for name, value in attrs do
                table.insert(attributes, {
                    Module = module,
                    Name = name,
                    Value = module:GetAttribute(name),
                    Written = value
                })
                module:SetAttribute(name, value)
            end
        end
        for _, write in writes do
            assert(source(write.Target.Module) == write.Source, "Source changed during config metadata updates")
        end
    end)
    if not ok then
        local rollbackErrors = {}
        for i = #attributes, 1, -1 do
            local attr = attributes[i]
            local restored, why = pcall(function()
                assert(attr.Module:GetAttribute(attr.Name) == attr.Written, "Metadata changed concurrently")
                attr.Module:SetAttribute(attr.Name, attr.Value)
            end)
            if not restored then
                table.insert(rollbackErrors, tostring(why))
            end
        end
        for i = #completed, 1, -1 do
            local write = completed[i]
            local restored, why = pcall(function()
                Scripts:UpdateSourceAsync(write.Target.Module, function(current)
                    assert(current == write.Source, "Source changed again; it was not overwritten during rollback")
                    return write.Target.Source
                end)
            end)
            if not restored then
                table.insert(rollbackErrors, tostring(why))
            end
        end
        for _, why in removeCreated(created) do
            table.insert(rollbackErrors, why)
        end
        if recording then
            pcall(function()
                history:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
            end)
        end
        error(tostring(err) .. (if #rollbackErrors > 0
            then " Some files could not be rolled back; reload both copies. " .. table.concat(rollbackErrors, "; ")
            else ""), 0)
    end
    if recording then
        pcall(function()
            history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
        end)
    end
end
function Project.SaveNew(key: string, config: unknown)
    key = Project.Key(key)
    local text = Serialize(S.Validate(config))
    local created = {}
    local ok, result = pcall(function()
        local module = newModule(newMasterRoot(created), key, created)
        writeAll({ { Target = capture(module), Source = text } }, created)
        local _, link = Project.Read(module)
        return link
    end)
    if not ok then
        removeCreated(created)
        error(result, 0)
    end
    return result
end
function Project.Save(link: Link, config: unknown)
    assert(not link.MissingRuntime, "The game copy is missing. Open Export and click Use in game to restore it.")
    local text = Serialize(S.Validate(config))
    local writes: { Write } = { { Target = link.Target, Source = text } }
    if link.Mirror then
        table.insert(writes, { Target = link.Mirror, Source = text })
    end
    writeAll(writes, {})
    local _, nextLink = Project.Read(link.Target.Module)
    return nextLink
end
function Project.GameTarget(key: string): Capture | false
    local module = Project.Find("Runtime", Project.Key(key))
    return if module then capture(module) else false
end
function Project.UseInGame(link: Link, config: unknown, key: string, expected: (Capture | false)?)
    assert(link.Kind == "Master", "Save a private master config before using it in game")
    key = Project.Key(key)
    local root = Project.RuntimeRoot(true)
    local text = Serialize(S.Validate(config))
    local created = {}
    local ok, result = pcall(function()
        local module = Project.Find("Runtime", key)
        if expected then
            assert(module == expected.Module, "The game config was replaced. Reopen Export before updating it.")
            check(expected)
            local owner = module:GetAttribute("ParticleStudioMasterKey")
            assert(
                owner == nil or owner == link.Key,
                "This game config belongs to another master. Choose a different key."
            )
        else
            assert(not module, "A game config appeared at this key. Reopen Export to review it.")
            module = newModule(root, key, created)
            expected = capture(module)
        end
        writeAll({
            { Target = link.Target, Source = text, Attributes = { ParticleStudioRuntimeKey = key } },
            { Target = expected :: Capture, Source = text, Attributes = { ParticleStudioMasterKey = link.Key } }
        }, created)
        local _, nextLink = Project.Read(link.Target.Module)
        return nextLink
    end)
    if not ok then
        removeCreated(created)
        error(result, 0)
    end
    return result
end
function Project.Snapshot(link: Link?): LinkSnapshot?
    if not link then
        return nil
    end
    local function item(record: Capture?): CaptureSnapshot?
        return if record
            then {
                Path = record.Path,
                Source = record.Source,
                RuntimeKey = record.RuntimeKey,
                MasterKey = record.MasterKey
            }
            else nil
    end
    return {
        Version = 1,
        Kind = link.Kind,
        Key = link.Key,
        RuntimeKey = link.RuntimeKey,
        MissingRuntime = link.MissingRuntime,
        Target = item(link.Target) :: CaptureSnapshot,
        Mirror = item(link.Mirror)
    }
end
function Project.Restore(data: LinkSnapshot?): Link?
    if data == nil then
        return nil
    end
    assert(type(data) == "table" and data.Version == 1, "Unsupported project config link")
    assert(
        data.Kind == "Master" or data.Kind == "Runtime" or data.Kind == "Selected",
        "Invalid project config location"
    )
    assert(
        type(data.Key) == "string" and (data.RuntimeKey == nil or type(data.RuntimeKey) == "string"),
        "Invalid project config key"
    )
    local function restore(record: CaptureSnapshot?): Capture?
        if record == nil then
            return nil
        end
        assert(
            type(record) == "table"
                and type(record.Source) == "string"
                and type(record.Path) == "table"
                and #record.Path >= 2
                and #record.Path <= 32,
            "Invalid config reference"
        )
        for _, part in record.Path do
            assert(type(part) == "string" and #part > 0 and #part <= 160, "Invalid config path")
        end
        local path = Storage.ResolvePath(record.Path)
        local module: Instance = game:GetService(path[1])
        for i = 2, #path do
            module = child(module, path[i]) :: Instance
            assert(
                module,
                "A linked config was removed. The draft has been kept; load the file again or save a new config."
            )
        end
        assert(module:IsA("ModuleScript"), "A linked config was replaced with another object")
        return {
            Module = module,
            Parent = module.Parent :: Instance,
            Name = module.Name,
            Path = path,
            Source = record.Source,
            RuntimeKey = record.RuntimeKey,
            MasterKey = record.MasterKey
        }
    end
    return {
        Kind = data.Kind,
        Key = data.Key,
        RuntimeKey = data.RuntimeKey,
        MissingRuntime = data.MissingRuntime == true,
        Target = assert(restore(data.Target)),
        Mirror = restore(data.Mirror)
    }
end
return Project
