local DataStoreService = require(game.ServerStorage.Modules.CloudServices).DataStoreService
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Codec = require(ReplicatedStorage.Shared.Information.AutoPlayPresetCodec)
local ShareCode = require(ReplicatedStorage.Shared.Information.AutoPlayShareCode)

local PresetShareStore = {}
PresetShareStore.__index = PresetShareStore

-- This namespace is permanent. Upgrade the stored codec, not the lookup namespace.
local STORE_NAME = "AutoPlaySharedPresets_v1"
local CACHE_LIMIT = 128
local MAX_COLLISION_ATTEMPTS = 4

function PresetShareStore.new(store: GlobalDataStore?, random: Random?)
    return setmetatable({
        Store = store,
        Random = random or Random.new(),
        CodesByPreset = {},
        PresetsByCode = {},
        CacheOrder = {}
    }, PresetShareStore)
end

function PresetShareStore:_getStore(): GlobalDataStore
    if not self.Store then
        self.Store = DataStoreService:GetDataStore(STORE_NAME)
    end
    return self.Store
end

function PresetShareStore:_cache(code: string, encoded: string)
    if self.PresetsByCode[code] == nil then
        if #self.CacheOrder >= CACHE_LIMIT then
            local oldest = table.remove(self.CacheOrder, 1)
            local previous = self.PresetsByCode[oldest]
            self.PresetsByCode[oldest] = nil
            if self.CodesByPreset[previous] == oldest then
                self.CodesByPreset[previous] = nil
            end
        end
        table.insert(self.CacheOrder, code)
    end
    self.CodesByPreset[encoded] = code
    self.PresetsByCode[code] = encoded
end

function PresetShareStore:Publish(preset: {}): (string?, string?)
    local encoded, message = Codec:Encode(preset)
    if not encoded then
        return nil, message
    end
    local cached = self.CodesByPreset[encoded]
    if cached then
        return ShareCode:Format(cached)
    end

    local record = { Version = 1, Encoded = encoded, CreatedAt = os.time() }
    for _ = 1, MAX_COLLISION_ATTEMPTS do
        local code = ShareCode:Generate(self.Random)
        local success, saved = pcall(function()
            return self:_getStore():UpdateAsync(code, function(existing)
                -- Codes are immutable snapshots. Never overwrite somebody else's code.
                if existing == nil then
                    return record
                end
                if typeof(existing) == "table" and existing.Version == 1 and existing.Encoded == encoded then
                    return existing
                end
                return nil
            end)
        end)
        if not success then
            return nil, "Sharing is unavailable. Please try again."
        end
        if typeof(saved) == "table" and saved.Version == 1 and saved.Encoded == encoded then
            self:_cache(code, encoded)
            return ShareCode:Format(code)
        end
    end
    return nil, "Could not create a code. Please try again."
end

function PresetShareStore:Resolve(input: any): ({}?, string?)
    local code, message = ShareCode:Normalize(input)
    if not code then
        return nil, message
    end
    local encoded = self.PresetsByCode[code]
    if not encoded then
        local success, record = pcall(function()
            return self:_getStore():GetAsync(code)
        end)
        if not success then
            return nil, "Import is unavailable. Please try again."
        end
        if record == nil then
            return nil, "Code not found. Check it and try again."
        end
        if typeof(record) ~= "table" or record.Version ~= 1 then
            return nil, "This preset code needs a newer game version."
        end
        encoded = record.Encoded
    end

    local preset, decodeMessage = Codec:Decode(encoded)
    if preset then
        self:_cache(code, encoded)
    end
    return preset, decodeMessage
end

return PresetShareStore
