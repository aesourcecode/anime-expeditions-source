local HttpService = game:GetService("HttpService")
local Overrides = require(script.Parent.Overrides)

-- Staged contract for CLIENT_CHANGE_SETTING, which accepts scalar settings. The live
-- PlayerClass.SetSettingValue removes a value equal to its default. Registering HUDLayout
-- with default "" therefore needs no player-data migration.
local SettingsCodec = {
    Key = "HUDLayout",
    Default = "",
    MaxBytes = 8192
}

function SettingsCodec.Decode(value: any)
    if value == nil or value == "" then
        return nil
    end
    if type(value) ~= "string" or #value > SettingsCodec.MaxBytes then
        return nil
    end
    local ok, saved = pcall(HttpService.JSONDecode, HttpService, value)
    if not ok or not Overrides.Validate(saved) then
        return nil
    end
    return saved
end

function SettingsCodec.Verify(value: any): boolean
    if value == "" then
        return true
    end
    return SettingsCodec.Decode(value) ~= nil
end

function SettingsCodec.Encode(snapshot): string
    local saved = Overrides.FromSnapshot(snapshot)
    if saved == nil then
        return SettingsCodec.Default
    end
    assert(Overrides.Validate(saved), "Invalid HUD layout")
    local encoded = HttpService:JSONEncode(saved)
    assert(#encoded <= SettingsCodec.MaxBytes, "HUD layout is too large")
    return encoded
end

return SettingsCodec
