local RunService = game:GetService("RunService")
local isRunning = RunService:IsRunning()

local Config = {}

Config.Values = {
    DisableFutureContent = false,
    DisableGuild = false,
    Update = 5
}

if RunService:IsServer() then
    const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
    local config = ConfigProvider.getConfigAsync()
    const isLocalConfig = RunService:IsStudio() and game.PlaceId == 0
    const gameplayValues = table.clone(Config.Values)
    const initialValues = {}
    local usingGameplayValues = false

    -- Read before changing Values or replicating anything. Removing keys while iterating
    -- Values could otherwise skip entries.
    for key in Config.Values do
        const initialValue = config:GetValue(key)
        if isLocalConfig and initialValue == nil then
            initialValues[key] = gameplayValues[key]
            usingGameplayValues = true
        else
            initialValues[key] = initialValue
        end
    end
    if usingGameplayValues then
        warn("Local config values are unavailable. Using existing gameplay values for missing keys.")
    end

    for key in table.clone(Config.Values) do
        const initialValue = initialValues[key]
        Config.Values[key] = initialValue
        script:SetAttribute(key, initialValue)

        config:GetValueChangedSignal(key):Connect(function(newValue)
            const value = if isLocalConfig and newValue == nil then gameplayValues[key] else newValue
            Config.Values[key] = value
            script:SetAttribute(key, value)
        end)
    end

    config.UpdateAvailable:Connect(function()
        config:Refresh()
    end)

    script:SetAttribute("Loaded", true)
elseif isRunning then
    if not script:GetAttribute("Loaded") then
        repeat
            script:GetAttributeChangedSignal("Loaded"):Wait()
        until script:GetAttribute("Loaded")
    end

    for key in table.clone(Config.Values) do
        Config.Values[key] = script:GetAttribute(key)

        script:GetAttributeChangedSignal(key):Connect(function()
            Config.Values[key] = script:GetAttribute(key)
        end)
    end
else
    Config.Values.Update = 2.5
end

return Config
