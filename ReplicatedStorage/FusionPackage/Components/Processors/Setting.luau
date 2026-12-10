local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope, setting: Fusion.UsedAs<string>?)
    local scope = innerScope(scope, Fusion, State)

    local playerSettings = scope:KeyOf(Dependencies.PlayerData, "Settings")
    local settingInfo = scope:KeyOf(Dependencies.Information.Settings.Info, setting)
    local defaultValue = scope:KeyOf(Dependencies.Information.Settings.Default, setting)
    local value = scope:KeyOf(playerSettings, setting)
    local description = scope:KeyOf(settingInfo, "Description")

    return {
        Setting = setting,
        Info = settingInfo,
        Value = scope:Fallback(value, defaultValue),
        RawValue = value,
        DefaultValue = defaultValue,

        Name = scope:Fallback(scope:KeyOf(settingInfo, "DisplayName"), setting),
        Description = description,
        HasDescription = description,

        InputType = scope:KeyOf(settingInfo, "InputType"),
        ClientPreview = scope:KeyOf(settingInfo, "ClientPreview"),

        Min = scope:KeyOf(settingInfo, "Min"),
        Max = scope:KeyOf(settingInfo, "Max"),
        Step = scope:KeyOf(settingInfo, "Step"),

        Action = scope:KeyOf(settingInfo, "Action"),
        Icon = scope:KeyOf(settingInfo, "Icon"),
        Gradient = scope:KeyOf(settingInfo, "Gradient")
    }
end

export type State = typeof(processor())
return processor
