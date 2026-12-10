local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local SettingProcessor = require(Package.Components.Processors.Setting)
local Components = {
    SettingProcessor = require(Package.Components.Processors.Setting),
    SettingsLabel = require(Package.Components.Menu.Settings.Label),
    Dropdown = require(script.Dropdown),
    Toggle = require(script.Toggle),
    Slider = require(script.Slider),
    Action = require(script.Action)
}

type Properties = {
    SettingStates: SettingProcessor.State?,
    Setting: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local settingStates = props.SettingStates or scope:SettingProcessor(props.Setting)

    return scope:SettingsLabel(Utils.merge(props, {
        Name = settingStates.Name,
        Description = settingStates.Description,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            Input = scope:Computed(function(use, scope: typeof(scope))
                local inputType = use(settingStates.InputType) or "Toggle"
                if scope[inputType] then
                    -- Shallow copy: props can hold state objects, which reference their
                    -- scope and can't be deep copied
                    local props = table.clone(props)
                    props.Size = nil
                    props.AutomaticSize = nil
                    return scope[inputType](scope, props)
                else
                    warn(`Unknown input type {inputType}`)
                end
            end)
        }
    }))
end
