-- Marked ModuleScripts are opt-in data providers. References live beside the editor;
-- their returned values are cached, copied into configs, never exported as requires.
local Storage = require(script.Parent.StudioStorage)
local Parse = require(script.Parent.DataParser)
local TextureInfo = require(script.Parent.TextureInfo)
local Http = game:GetService("HttpService")
local Scripts = game:GetService("ScriptEditorService")
export type Entry<T> = { Key: string, Value: T, Label: string, Locations: { string }, Search: string }
type Draft<T> = {
    Key: string,
    Value: T,
    Label: string,
    Locations: { string },
    Search: string?,
    SearchParts: { string }?
}
type CacheEntry = {
    Gradients: { Entry<ColorSequence> },
    Images: { Entry<string> },
    Kind: string,
    Module: ModuleScript,
    Name: string,
    Source: string
}
export type Record = {
    Entry: ObjectValue,
    Error: string?,
    Gradients: number,
    Images: number,
    Kind: string,
    Module: Instance?,
    Name: string
}
export type Api = {
    Busy: boolean,
    Gradients: { Entry<ColorSequence> },
    Images: { Entry<string> },
    Issues: { string },
    Loaded: boolean,
    Records: { Record },
    Refresh: (self: Api, force: boolean?) -> (),
    Register: (self: Api, modules: { Instance }, kind: string) -> (),
    Remove: (self: Api, entry: ObjectValue) -> (),
    Revision: number,
    Watch: (self: Api, owner: { unknown }, callback: () -> ()) -> ()
}
local Sources = { Kinds = { "Images", "Gradients", "Both" }, MaxSources = 64 }
function Sources.GradientKey(sequence: ColorSequence): string
    local parts = {}
    for _, key in sequence.Keypoints do
        local c = key.Value
        parts[#parts + 1] = string.format("%.17g,%.17g,%.17g,%.17g", key.Time, c.R, c.G, c.B)
    end
    return table.concat(parts, ";")
end
local function imageId(value: unknown): string?
    if type(value) == "number" then
        if value ~= value or value <= 0 or value % 1 ~= 0 or value > 9007199254740991 then
            return nil
        end
        value = string.format("%.0f", value)
    end
    if type(value) ~= "string" then
        return nil
    end
    local normalized = TextureInfo.Normalize(value)
    if normalized == "rbxassetid://0" then
        return nil
    end
    if
        normalized:match("^rbxassetid://%d+$")
        or normalized:match("^rbxasset://.+")
        or normalized:match("^rbxthumb://.+")
    then
        return normalized
    end
    return nil
end
function Sources.Extract(
    value: unknown,
    kind: string,
    name: string,
    check: (() -> ())?
): ({ Entry<string> }, { Entry<ColorSequence> })
    assert(type(value) == "table" and typeof(value) == "table", "Source ModuleScript must return a dictionary or array")
    local images: { [string]: Draft<string> } = {}
    local gradients: { [string]: Draft<ColorSequence> } = {}
    local seen: { [unknown]: boolean } = {}
    local count = 0
    local function add<T>(target: { [string]: Draft<T> }, key: string, value: T, path: string)
        local entry = target[key]
        if not entry then
            local created: Draft<T> =
                { Key = key, Value = value, Label = name .. " / " .. path, Locations = {}, SearchParts = {} }
            entry = created
            target[key] = entry
        end
        entry.Locations[#entry.Locations + 1] = name .. " / " .. path
        local parts = entry.SearchParts :: { string }
        parts[#parts + 1] = path
    end
    local function visit(data: unknown, path: string, depth: number): ()
        count += 1
        assert(count <= 200000 and depth <= 32, "Source dictionary is too large or deeply nested")
        if check and count % 256 == 0 then
            check()
        end
        if typeof(data) == "ColorSequence" then
            if kind ~= "Images" then
                add(gradients, Sources.GradientKey(data), data, path)
            end
        elseif typeof(data) == "table" then
            if seen[data] then
                return
            end
            seen[data] = true
            local dictionary = data :: { [unknown]: unknown }
            local keys: { string | number } = {}
            for key in dictionary do
                if type(key) == "string" or type(key) == "number" then
                    keys[#keys + 1] = key
                end
            end
            table.sort(keys, function(a, b)
                return tostring(a) < tostring(b)
            end)
            for _, key in keys do
                visit(dictionary[key], if path == "" then tostring(key) else path .. " / " .. tostring(key), depth + 1)
            end
        elseif kind ~= "Gradients" then
            local id = imageId(data)
            if id then
                add(images, id, id, path)
            end
        end
    end
    visit(value, "", 0)
    local function finish<T>(map: { [string]: Draft<T> }): { Entry<T> }
        local out: { Entry<T> } = {}
        for _, entry in map do
            entry.Search = (name .. " " .. table.concat(entry.SearchParts :: { string }, " ")):lower()
            entry.SearchParts = nil
            out[#out + 1] = entry :: Entry<T>
        end
        table.sort(out, function(a: Entry<T>, b: Entry<T>)
            return a.Label < b.Label
        end)
        return out
    end
    return finish(images), finish(gradients)
end
local function readModule(module: ModuleScript, source: string): unknown
    local parsed, value = pcall(Parse, source)
    if parsed then
        return value
    end
    -- The author explicitly marked this module as a source. Complex dictionaries can use
    -- normal Luau and sibling requires; a temporary copy avoids stale require caches.
    local copy = module:Clone()
    assert(copy, "Could not copy the source module; enable its Archivable property")
    copy.Name = "__ParticleStudioSource_" .. Http:GenerateGUID(false)
    copy.Source = source
    copy.Parent = module.Parent
    local ok, result = pcall(require, copy)
    copy:Destroy()
    assert(ok, "Source module failed: " .. tostring(result))
    return result
end
function Sources.new(scope: { unknown }, pluginObject: Plugin?): Api
    local api = { Images = {}, Gradients = {}, Records = {}, Issues = {}, Revision = 0, Busy = false, Loaded = false }
    local alive = true
    local cache: { [ObjectValue]: CacheEntry } = {}
    local watchers: { [() -> ()]: boolean } = {}
    local pending = false
    local registryStamp = ""
    local function entries(): { ObjectValue }
        local root = Storage.Folder("Sources", false)
        local result: { ObjectValue } = {}
        if root then
            for _, entry in root:GetChildren() do
                local kind = entry:GetAttribute("Kind")
                if entry:IsA("ObjectValue") and type(kind) == "string" and table.find(Sources.Kinds, kind) then
                    result[#result + 1] = entry
                end
            end
        end
        table.sort(result, function(a: ObjectValue, b: ObjectValue)
            return a.Name < b.Name
        end)
        return result
    end
    local function stamp(): string
        local out: { string } = {}
        for _, entry in entries() do
            out[#out + 1] = entry.Name
                .. ":"
                .. tostring(entry:GetAttribute("Kind"))
                .. ":"
                .. (if entry.Value then entry.Value:GetFullName() else "Missing")
        end
        return table.concat(out, "\n")
    end
    local function publish()
        for fn in table.clone(watchers) do
            if alive and watchers[fn] then
                fn()
            end
        end
    end
    function api.Watch(_self: Api, owner: { unknown }, callback: () -> ()): ()
        watchers[callback] = true
        table.insert(owner, function()
            watchers[callback] = nil
        end)
    end
    function api.Refresh(self: Api, force: boolean?): ()
        if not alive then
            return
        end
        if self.Busy then
            pending = true
            return
        end
        self.Busy = true
        publish()
        local ok, err = pcall(function()
            local nextCache: { [ObjectValue]: CacheEntry } = {}
            local records: { Record } = {}
            local issues: { string } = {}
            local changed = not self.Loaded
            local last = os.clock()
            local function check()
                assert(alive, "Source refresh cancelled")
                if task.wait and os.clock() - last >= 0.008 then
                    task.wait()
                    last = os.clock()
                end
            end
            for _, entry in entries() do
                check()
                local module = entry.Value
                local kind = entry:GetAttribute("Kind")
                local old = cache[entry]
                assert(type(kind) == "string" and table.find(Sources.Kinds, kind), "Source kind is invalid")
                local label = entry:GetAttribute("Label")
                local name = if module then module.Name elseif type(label) == "string" then label else "Missing module"
                local record: Record =
                    { Entry = entry, Module = module, Kind = kind, Name = name, Images = 0, Gradients = 0 }
                local read, source = pcall(function()
                    assert(module and module:IsA("ModuleScript") and module.Parent, "Source module is missing")
                    return Scripts:GetEditorSource(module)
                end)
                local data = old
                if not read then
                    record.Error = tostring(source)
                    data = nil
                elseif
                    force
                    or not old
                    or old.Module ~= module
                    or old.Source ~= source
                    or old.Kind ~= kind
                    or old.Name ~= name
                then
                    local loaded, result = pcall(function(): CacheEntry
                        assert(module and module:IsA("ModuleScript") and module.Parent, "Source module is missing")
                        local images, gradients = Sources.Extract(readModule(module, source), kind, name, check)
                        return {
                            Module = module,
                            Kind = kind,
                            Name = name,
                            Source = source,
                            Images = images,
                            Gradients = gradients
                        }
                    end)
                    if loaded then
                        data = result
                    else
                        record.Error = tostring(result)
                        data = if old and old.Module == module and old.Kind == kind then old else nil
                    end
                end
                if data ~= old then
                    changed = true
                end
                if data then
                    nextCache[entry] = data
                    record.Images = #data.Images
                    record.Gradients = #data.Gradients
                end
                if record.Error then
                    issues[#issues + 1] = name .. ": " .. record.Error
                end
                records[#records + 1] = record
            end
            for entry in cache do
                if not nextCache[entry] then
                    changed = true
                end
            end
            if not alive then
                return
            end
            self.Records = records
            self.Issues = issues
            if changed then
                local function merge<T>(pick: (CacheEntry) -> { Entry<T> }): { Entry<T> }
                    local result: { Draft<T> } = {}
                    local map: { [string]: Draft<T> } = {}
                    local visited = 0
                    for _, record in records do
                        local data = nextCache[record.Entry]
                        if data then
                            for _, value in pick(data) do
                                visited += 1
                                if visited % 256 == 0 then
                                    check()
                                end
                                local existing = map[value.Key]
                                if not existing then
                                    const created: Draft<T> = {
                                        Key = value.Key,
                                        Value = value.Value,
                                        Label = value.Label,
                                        Locations = {},
                                        SearchParts = {}
                                    }
                                    existing = created
                                    map[value.Key] = created
                                    result[#result + 1] = created
                                end
                                for _, location in value.Locations do
                                    existing.Locations[#existing.Locations + 1] = location
                                end
                                local parts = existing.SearchParts :: { string }
                                parts[#parts + 1] = value.Search
                            end
                        end
                    end
                    assert(#result <= 100000, "Source libraries support at most 100,000 unique entries per type")
                    for _, entry in result do
                        entry.Search = table.concat(entry.SearchParts :: { string }, " ")
                        entry.SearchParts = nil
                    end
                    table.sort(result, function(a: Draft<T>, b: Draft<T>)
                        return a.Label < b.Label
                    end)
                    return result :: { Entry<T> }
                end
                local images, gradients =
                    merge(function(data: CacheEntry)
                        return data.Images
                    end), merge(function(data: CacheEntry)
                        return data.Gradients
                    end)
                self.Images, self.Gradients = images, gradients
                self.Revision += 1
            end
            cache = nextCache
            self.Loaded = true
            registryStamp = stamp()
        end)
        self.Busy = false
        if not ok and alive then
            self.Issues = { tostring(err) }
        end
        publish()
        if pending and alive then
            pending = false
            task.defer(function()
                if alive then
                    self:Refresh(true)
                end
            end)
        end
    end
    local function mutate(label: string, callback: () -> ()): ()
        assert(not game:GetService("RunService"):IsRunning(), "Mark sources in Studio edit mode")
        local service = game:GetService("ChangeHistoryService")
        local recording = nil
        if pluginObject and service.OnUndo then
            recording = service:TryBeginRecording("ParticleStudioSources", "Particle Studio: " .. label)
            assert(recording, "Finish the current Studio action and try again")
        end
        local ok, err = pcall(callback)
        if recording then
            service:FinishRecording(
                recording,
                if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
            )
        end
        assert(ok, tostring(err))
        api:Refresh(false)
    end
    function api.Register(_self: Api, modules: { Instance }, kind: string): ()
        assert(table.find(Sources.Kinds, kind), "Choose Images, Gradients or Both")
        assert(#modules > 0, "Select one or more ModuleScripts in Explorer")
        local unique: { [ModuleScript]: boolean } = {}
        local existing: { [Instance]: ObjectValue } = {}
        local count = 0
        for _, entry in entries() do
            if entry.Value then
                existing[entry.Value] = entry
            end
            count += 1
        end
        for _, module in modules do
            assert(
                module:IsA("ModuleScript") and module.Parent,
                "Select ModuleScripts containing image IDs or ColorSequences"
            )
            if not unique[module] then
                unique[module] = true
                if not existing[module] then
                    count += 1
                end
            end
        end
        assert(count <= Sources.MaxSources, "Use at most 64 source ModuleScripts")
        mutate("Mark asset sources", function()
            local root = Storage.Folder("Sources", true)
            for module in unique do
                local entry = existing[module]
                if not entry then
                    entry = Instance.new("ObjectValue")
                    entry.Name = "Source_" .. Http:GenerateGUID(false)
                    entry.Value = module
                end
                entry:SetAttribute("Kind", kind)
                entry:SetAttribute("Label", module.Name)
                entry.Parent = root
            end
        end)
    end
    function api.Remove(_self: Api, entry: ObjectValue): ()
        local root = Storage.Folder("Sources", false)
        assert(root and entry.Parent == root, "Source reference is no longer registered")
        mutate("Unmark asset source", function()
            entry.Parent = nil
        end) -- Retain identity for native redo.
    end
    local history = game:GetService("ChangeHistoryService")
    local function historyChanged()
        if alive and stamp() ~= registryStamp then
            task.defer(function()
                if alive then
                    api:Refresh(false)
                end
            end)
        end
    end
    if pluginObject and history.OnUndo and history.OnRedo then
        table.insert(scope, history.OnUndo:Connect(historyChanged))
        table.insert(scope, history.OnRedo:Connect(historyChanged))
    end
    table.insert(scope, function()
        alive = false
        table.clear(cache)
        table.clear(watchers)
        api.Images = {}
        api.Gradients = {}
        api.Records = {}
    end)
    return api
end
return Sources
