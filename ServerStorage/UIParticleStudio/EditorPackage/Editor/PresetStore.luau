local HttpService = game:GetService("HttpService")
local Parse = require(script.Parent.DataParser)
local S = require(script.Parent.Schema)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local PropertyClipboard = require(script.Parent.PropertyClipboard)
local CLIPBOARD_KEY = "UIParticleStudio_LayerClipboard_v1"
local layerClipboard = nil -- Also supports standalone editors without a Plugin.
local PROPERTY_CLIPBOARD_KEY = "UIParticleStudio_PropertyClipboard_v1"
local propertyClipboard = nil
export type Record = { Id: string, Name: string, Source: string, [unknown]: unknown }
local Store = {}
Store.__index = Store
function Store.new(pluginObject, key)
    return setmetatable({ Plugin = pluginObject, Key = key or "UIParticleStudioPresets_v1" }, Store)
end
function Store:Read()
    assert(self.Plugin, "Persistent saves require the UI Labs environment Plugin. Export remains available.")
    local raw = self.Plugin:GetSetting(self.Key)
    if raw == nil then
        return { Version = 1, Records = {} }
    end
    assert(type(raw) == "string", "Saved preset data has an unsupported format")
    local data = HttpService:JSONDecode(raw)
    assert(
        type(data) == "table" and data.Version == 1 and type(data.Records) == "table",
        "Unsupported preset collection version"
    )
    local ids = {}
    for _, record in data.Records do
        assert(
            type(record.Id) == "string" and type(record.Name) == "string" and type(record.Source) == "string",
            "Invalid saved preset entry"
        )
        assert(not ids[record.Id], "Duplicate saved preset ID")
        ids[record.Id] = true
    end
    return data
end
function Store:List()
    local records = self:Read().Records
    table.sort(records, function(a, b)
        return a.Name:lower() < b.Name:lower()
    end)
    return records
end
function Store:Load(record)
    return S.Upgrade(S.Validate(Parse(record.Source)))
end
function Store:Write(data)
    local encoded = HttpService:JSONEncode(data)
    self.Plugin:SetSetting(self.Key, encoded)
    assert(
        self.Plugin:GetSetting(self.Key) == encoded,
        "Save could not be verified. Export your preset and retry Save."
    )
end
function Store:Save(name, config, previous)
    name = name:match("^%s*(.-)%s*$")
    assert(#name > 0 and #name <= 80, "Preset name must be 1..80 characters")
    S.Validate(config)
    local data = self:Read()
    local id = if previous then previous.Id else HttpService:GenerateGUID(false)
    local found = nil
    for i, record in data.Records do
        if record.Id == id then
            assert(
                previous and record.Source == previous.Source and record.Name == previous.Name,
                "This preset changed in another editor. Reload saved presets before saving."
            )
            found = i
            break
        end
    end
    assert(not previous or found, "This preset was removed in another editor. Save it as a new preset.")
    local record = { Id = id, Name = name, Source = Serialize(config) }
    if found then
        data.Records[found] = record
    else
        table.insert(data.Records, record)
    end
    self:Write(data)
    return record
end
function Store:Delete(previous)
    local data = self:Read()
    local found = false
    for i, record in data.Records do
        if record.Id == previous.Id then
            assert(
                record.Source == previous.Source and record.Name == previous.Name,
                "This preset changed in another editor. Reload before deleting."
            )
            table.remove(data.Records, i)
            found = true
            break
        end
    end
    assert(found, "Preset was already removed")
    self:Write(data)
end
function Store:CopyLayer(layer)
    self:CopyLayers({ layer })
end
function Store:CopyLayers(layers)
    local project = { Version = 2, Layers = S.Clone(layers) }
    S.Validate(project)
    local source = Serialize(project)
    if self.Plugin then
        self.Plugin:SetSetting(CLIPBOARD_KEY, source)
    end
    layerClipboard = source
end
function Store:ReadLayerClipboard()
    local source = if self.Plugin then self.Plugin:GetSetting(CLIPBOARD_KEY) else layerClipboard
    assert(type(source) == "string" and #source > 0, "Copy a layer in Particle Studio before pasting")
    local project = Parse(source) -- Data parser; clipboard text is never executed.
    assert(
        type(project) == "table"
            and project.Version == 2
            and type(project.Layers) == "table"
            and #project.Layers >= 1
            and #project.Layers <= 32,
        "The layer clipboard must contain 1..32 layers"
    )
    return S.AsProject(project)
end
function Store:CopyProperties(config, paths)
    local source = Serialize(PropertyClipboard.Capture(config, paths))
    if self.Plugin then
        self.Plugin:SetSetting(PROPERTY_CLIPBOARD_KEY, source)
    end
    propertyClipboard = source
end
function Store:ReadPropertyClipboard()
    local source = if self.Plugin then self.Plugin:GetSetting(PROPERTY_CLIPBOARD_KEY) else propertyClipboard
    assert(type(source) == "string" and #source > 0, "Copy properties in Particle Studio before pasting")
    return PropertyClipboard.Validate(Parse(source))
end
function Store:ReadSession()
    if not self.Plugin then
        return nil
    end
    local raw = self.Plugin:GetSetting(self.Key .. "_Session_v1")
    if raw == nil then
        return nil
    end
    assert(type(raw) == "string", "Editor session has an unsupported format")
    local data = HttpService:JSONDecode(raw)
    assert(type(data) == "table" and data.Version == 1, "Unsupported editor session version")
    assert(type(data.ConfigSource) == "string" and type(data.Name) == "string", "Invalid editor session draft")
    data.Config = S.Upgrade(S.Validate(Parse(data.ConfigSource)))
    assert(data.SavedSource == nil or type(data.SavedSource) == "string", "Invalid session baseline")
    if data.SavedSource then
        -- Formatting changes must not mark an otherwise unchanged restored preset dirty.
        -- Keep Record.Source intact for stale-save detection.
        local ok, baseline = pcall(function()
            return Serialize(S.Upgrade(S.Validate(Parse(data.SavedSource))))
        end)
        data.SavedSource = if ok then baseline else nil
    end
    assert(data.SavedName == nil or type(data.SavedName) == "string", "Invalid session name")
    if data.Record ~= nil then
        local r = data.Record
        assert(
            type(r) == "table" and type(r.Id) == "string" and type(r.Name) == "string" and type(r.Source) == "string",
            "Invalid session preset reference"
        )
    end
    return data
end
function Store:WriteSession(data)
    if not self.Plugin then
        return false
    end
    local encoded = HttpService:JSONEncode(data)
    local key = self.Key .. "_Session_v1"
    if self.Plugin:GetSetting(key) == encoded then
        return true
    end
    self.Plugin:SetSetting(key, encoded)
    assert(
        self.Plugin:GetSetting(key) == encoded,
        "Editor session could not be saved. Save or export your draft before closing."
    )
    return true
end
return Store
