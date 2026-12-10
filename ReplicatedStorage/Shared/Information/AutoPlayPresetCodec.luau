local EncodingService = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AutoPlayUtils = require(script.Parent.AutoPlayUtils)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local Codec = {}
Codec.Prefix = "AEAP2:"
Codec.MaxCodeLength = 65536
Codec.MaxDecodedLength = 262144

local LEGACY_PREFIX = "AEAP1:"
local MAX_WIRE_SLOTS = 64
local ORIGINAL_SLOT_COUNT = 6

local function requireNumber(value: any, minimum: number, maximum: number, integer: boolean?): number
    assert(typeof(value) == "number" and math.isfinite(value), "Invalid number")
    assert(value >= minimum and value <= maximum, "Number outside the allowed range")
    assert(not integer or value % 1 == 0, "Expected a whole number")
    return value
end

local function requireArray(value: any, maximum: number): number
    assert(typeof(value) == "table", "Invalid list")
    local count = #value
    assert(count <= maximum, "Too many entries")
    local actualCount = 0
    for key in value do
        requireNumber(key, 1, count, true)
        actualCount += 1
    end
    assert(actualCount == count, "Invalid list")
    return count
end

local function readToggle(value: any): boolean
    assert(typeof(value) == "boolean", "Invalid toggle")
    return value
end

local function readRange(value: any): number
    return requireNumber(value, 0, AutoPlayUtils.MaxRange)
end

local function readLimit(value: any): number
    local value = requireNumber(value, -1, AutoPlayUtils.MaxWave, true)
    assert(value == -1 or value >= 1, "Invalid limit")
    return value
end

local function readMinWave(value: any): number
    return requireNumber(value, -1, AutoPlayUtils.MaxWave, true)
end

local function readPriority(value: any): number
    return requireNumber(value, 1, AutoPlayUtils.MaxAutoUpgradePriority, true)
end

local function readTarget(value: any): string
    assert(typeof(value) == "string" and table.find(UnitUtils.TargetPriorities, value), "Invalid targeting")
    return value
end

local function readUpgradeMode(value: any): string
    assert(typeof(value) == "string" and AutoPlayUtils.UpgradeModes[value], "Invalid upgrade mode")
    return value
end

-- Wire keys and omitted-value defaults are permanent. Add settings with unused keys.
-- Renames can keep their key; incompatible meaning changes need a new version reader.
-- Never derive these defaults from gameplay defaults: old codes must retain their
-- meaning.
local PresetFields = {
    r = { Name = "NonFarmUnitRange", Default = 9, Read = readRange },
    f = { Name = "FarmUnitRange", Default = 28, Read = readRange },
    u = { Name = "UpgradeMode", Default = "Sequential", Read = readUpgradeMode }
}
local SlotFields = {
    e = { Name = "Enabled", Default = true, Read = readToggle },
    u = { Name = "AutoUpgrade", Default = false, Read = readToggle },
    a = { Name = "AutoAbilities", Default = false, Read = readToggle },
    p = { Name = "AutoUpgradePriority", Read = readPriority },
    t = { Name = "Targeting", Default = "First", Read = readTarget },
    l = { Name = "PlacementLimit", Default = -1, Read = readLimit },
    g = { Name = "MaxUpgrade", Default = -1, Read = readLimit },
    n = { Name = "MinWave", Default = -1, Read = readMinWave },
    x = { Name = "MaxWave", Default = -1, Read = readLimit },
    w = { Name = "AutoAbilityStartWave", Default = -1, Read = readLimit }
}
-- Frozen v1 positions. Position 11 is always the map-zone table.
local LegacySlotKeys = { "e", "u", "a", "p", "t", "l", "g", "n", "x", "w" }

local function slotDefault(key: string, field: {}, slotIndex: number): any
    return if key == "p" then math.clamp(slotIndex, 1, ORIGINAL_SLOT_COUNT) else field.Default
end

local function readMaps(value: any, readValue: (any) -> any): {}
    assert(typeof(value) == "table", "Invalid maps")
    local output = {}
    local count = 0
    for mapKey, mapValue in value do
        count += 1
        assert(count <= AutoPlayUtils.MaxSavedMaps, "Too many maps")
        assert(typeof(mapKey) == "string" and #mapKey > 0 and #mapKey <= 100, "Invalid map")
        assert(utf8.len(mapKey) and not string.find(mapKey, "%c"), "Invalid map")
        output[mapKey] = readValue(mapValue)
    end
    return output
end

local function readPosition(values: {}, startIndex: number): {}
    local maximum = AutoPlayUtils.MaxCoordinate
    return {
        X = requireNumber(values[startIndex], -maximum, maximum),
        Y = requireNumber(values[startIndex + 1], -maximum, maximum),
        Z = requireNumber(values[startIndex + 2], -maximum, maximum)
    }
end

local function readZones(value: any): {}
    return readMaps(value, function(zones)
        requireArray(zones, AutoPlayUtils.MaxPlacementZones)
        local output = {}
        for _, zone in zones do
            assert(requireArray(zone, 4) == 4, "Invalid zone")
            table.insert(output, {
                Position = readPosition(zone, 1),
                Radius = readRange(zone[4])
            })
        end
        return output
    end)
end

local function readAnchors(value: any): {}
    return readMaps(value, function(anchor)
        assert(requireArray(anchor, 4) == 4, "Invalid anchor")
        if anchor[1] == "Position" then
            return { Position = readPosition(anchor, 2) }
        end
        assert(anchor[1] == "Path", "Invalid anchor type")
        local pathIndex = anchor[2]
        if typeof(pathIndex) == "number" then
            requireNumber(pathIndex, -10000, 10000, true)
        else
            assert(typeof(pathIndex) == "string" and #pathIndex <= 100, "Invalid path")
        end
        return {
            PathIndex = pathIndex,
            WaypointIndex = requireNumber(anchor[3], 1, 100000, true),
            PathProgress = requireNumber(anchor[4], 0, 0.999)
        }
    end)
end

local function readSlot(values: any, slotIndex: number): {}
    assert(typeof(values) == "table", "Invalid slot settings")
    -- Newly added gameplay settings start with their current defaults.
    local slot = AutoPlayUtils:GetDefaultSlot(slotIndex)
    slot.PlacementZones = {}
    for key, field in SlotFields do
        local value = values[key]
        if value == nil then
            value = slotDefault(key, field, slotIndex)
        end
        slot[field.Name] = field.Read(value)
    end
    -- Missing legacy fields remain Off; only the new marker requests inheritance.
    if values.i ~= nil and readToggle(values.i) then
        slot.AutoAbilities = nil
    end
    assert(slot.MinWave == -1 or slot.MaxWave == -1 or slot.MinWave <= slot.MaxWave, "Invalid wave order")
    if values.z ~= nil then
        slot.PlacementZones = readZones(values.z)
    end
    return slot
end

local function readV2(payload: {}, presetIndex: number): {}
    local preset = AutoPlayUtils:GetDefaultPreset(presetIndex)
    preset.MapAnchors = {}
    for key, field in PresetFields do
        local value = payload[key]
        if value == nil then
            value = field.Default
        end
        preset[field.Name] = field.Read(value)
    end
    assert(preset.FarmUnitRange >= preset.NonFarmUnitRange, "Invalid ranges")
    for index = 1, math.min(AutoPlayUtils.MaxSlots, ORIGINAL_SLOT_COUNT) do
        preset.Slots[tostring(index)] = readSlot({}, index)
    end
    if payload.s ~= nil then
        assert(typeof(payload.s) == "table", "Invalid slots")
        local count = 0
        for key, values in payload.s do
            count += 1
            assert(count <= MAX_WIRE_SLOTS, "Too many slots")
            assert(typeof(key) == "string", "Invalid slot")
            local index = requireNumber(tonumber(key), 1, MAX_WIRE_SLOTS, true)
            assert(tostring(index) == key and typeof(values) == "table", "Invalid slot")
            -- Preserve the supported slots if a later version adds more hotbar slots.
            if index <= AutoPlayUtils.MaxSlots then
                preset.Slots[key] = readSlot(values, index)
            end
        end
    end
    if payload.a ~= nil then
        preset.MapAnchors = readAnchors(payload.a)
    end
    -- Unknown optional keys are intentionally ignored; only known settings reach
    -- gameplay.
    return preset
end

local function readV1(payload: {}, presetIndex: number): {}
    assert(requireArray(payload.R, 2) == 2, "Invalid ranges")
    requireArray(payload.S, MAX_WIRE_SLOTS)
    local migrated = {
        V = 2,
        r = payload.R[1],
        f = payload.R[2],
        u = readUpgradeMode(payload.U),
        s = {},
        a = payload.A
    }
    for index, values in payload.S do
        assert(requireArray(values, 11) >= 5, "Invalid slot settings")
        local slot = {}
        for position, key in LegacySlotKeys do
            slot[key] = values[position]
        end
        slot.z = values[11]
        migrated.s[tostring(index)] = slot
    end
    return readV2(migrated, presetIndex)
end

local Readers = { [1] = readV1, [2] = readV2 }

function Codec:ToPayload(preset: {}): {}
    local preset = AutoPlayUtils:NormalizePreset(preset, 1)
    local payload = { V = 2 }
    for key, field in PresetFields do
        if preset[field.Name] ~= field.Default then
            payload[key] = preset[field.Name]
        end
    end

    local slots = {}
    for index = 1, AutoPlayUtils.MaxSlots do
        local slot = preset.Slots[tostring(index)]
        local values = {}
        for key, field in SlotFields do
            if slot[field.Name] ~= slotDefault(key, field, index) then
                values[key] = slot[field.Name]
            end
        end
        if slot.AutoAbilities == nil then
            values.i = true
        end
        local maps = {}
        for mapKey, zones in slot.PlacementZones do
            local packedZones = {}
            for _, zone in zones do
                local position = zone.Position
                table.insert(packedZones, { position.X, position.Y, position.Z, zone.Radius })
            end
            if #packedZones > 0 then
                maps[mapKey] = packedZones
            end
        end
        if next(maps) then
            values.z = maps
        end
        if next(values) then
            slots[tostring(index)] = values
        end
    end
    if next(slots) then
        payload.s = slots
    end

    local anchors = {}
    for mapKey, anchor in preset.MapAnchors do
        if anchor.Position then
            local position = anchor.Position
            anchors[mapKey] = { "Position", position.X, position.Y, position.Z }
        else
            anchors[mapKey] = { "Path", anchor.PathIndex, anchor.WaypointIndex, anchor.PathProgress }
        end
    end
    if next(anchors) then
        payload.a = anchors
    end
    return payload
end

function Codec:FromPayload(payload: any, presetIndex: number?): ({}?, string?)
    if typeof(payload) ~= "table" or typeof(payload.V) ~= "number" then
        return nil, "This preset code contains invalid settings."
    end
    local reader = Readers[payload.V]
    if not reader then
        return nil, "This preset code needs a newer game version."
    end
    local success, preset = pcall(reader, payload, presetIndex or 1)
    if not success then
        return nil, "This preset code contains invalid or unsupported settings."
    end
    return preset
end

function Codec:Encode(preset: {}): (string?, string?)
    local payload = self:ToPayload(preset)
    local validated, message = self:FromPayload(payload)
    if not validated then
        return nil, message
    end

    local success, code = pcall(function()
        local json = HttpService:JSONEncode(payload)
        assert(#json <= self.MaxDecodedLength, "Preset too large")
        local compressed = EncodingService:CompressBuffer(buffer.fromstring(json), Enum.CompressionAlgorithm.Zstd, 3)
        return self.Prefix .. buffer.tostring(EncodingService:Base64Encode(compressed))
    end)
    if not success or #code > self.MaxCodeLength then
        return nil, "This preset has too many saved zones to share."
    end
    return code
end

function Codec:Decode(code: any): ({}?, string?)
    if typeof(code) ~= "string" or #code > self.MaxCodeLength then
        return nil, "Enter a valid Auto Play preset code."
    end
    code = string.match(code, "^%s*(.-)%s*$") or ""
    local legacy = string.sub(code, 1, #LEGACY_PREFIX) == LEGACY_PREFIX
    if not legacy and string.sub(code, 1, #self.Prefix) ~= self.Prefix then
        if string.match(code, "^AEAP%d+:") then
            return nil, "This preset code needs a newer game version."
        end
        return nil, "This is not a supported Auto Play preset code."
    end

    local success, payload = pcall(function()
        if legacy then
            local decoded = HttpService:JSONDecode(string.sub(code, #LEGACY_PREFIX + 1))
            assert(typeof(decoded) == "table" and decoded.V == 1, "Invalid legacy version")
            return decoded
        end
        local encoded = string.gsub(string.sub(code, #self.Prefix + 1), "%s", "")
        local compressed = EncodingService:Base64Decode(buffer.fromstring(encoded))
        -- Bound untrusted input before allocating its decompressed contents.
        local size = EncodingService:GetDecompressedBufferSize(compressed, Enum.CompressionAlgorithm.Zstd)
        assert(size and size > 0 and size <= self.MaxDecodedLength, "Preset too large or invalid")
        local decoded = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
        assert(buffer.len(decoded) == size, "Invalid decompressed size")
        local payload = HttpService:JSONDecode(buffer.tostring(decoded))
        assert(typeof(payload) == "table" and payload.V == 2, "Invalid version")
        return payload
    end)
    if not success then
        return nil, "The preset code is incomplete or invalid."
    end
    return self:FromPayload(payload)
end

return Codec
