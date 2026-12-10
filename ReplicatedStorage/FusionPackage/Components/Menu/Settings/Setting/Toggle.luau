local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local SettingProcessor = require(Package.Components.Processors.Setting)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = Block.Properties & {
    SettingStates: SettingProcessor.State,
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Value: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>,
    ShowText: Fusion.UsedAs<boolean>?,

    OnChange: (newValue: boolean) -> nil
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
            props[Children],

            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Icon = scope:Switch(settingStates.Value)({
                    Default = Images.Icons_26px.Close,
                    [true] = Images.Icons_26px.Check
                }),
                Text = scope:Switch(props.ShowText)({
                    [true] = scope:Switch(settingStates.Value)({
                        Default = "Disabled",
                        [true] = "Enabled"
                    })
                }),
                TextSize = 22,
                Gradient = scope:Switch(settingStates.Value)({
                    Default = Colors.Gradients.Red,
                    [true] = Colors.Gradients.Green
                }),

                [OnEvent("Activated")] = function()
                    props.OnChange(not peek(settingStates.Value))
                end
            })
        }
    }))
end
