local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local SettingProcessor = require(Package.Components.Processors.Setting)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = {
    SettingStates: SettingProcessor.State,
    OnChange: (newValue: boolean) -> nil,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(56, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Right
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local settingStates = props.SettingStates or props

    return scope:Block(Utils.merge(props, {
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Icon = settingStates.Icon,
                Text = settingStates.Text,
                TextSize = 22,
                Gradient = settingStates.Gradient,

                [OnEvent("Activated")] = function()
                    Actions[peek(settingStates.Action)]()
                end
            })
        }
    }))
end
