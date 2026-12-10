local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = PrimaryButton.Properties & {
    Value: Fusion.UsedAs<boolean>?,
    EnabledIcon: Fusion.UsedAs<string>?,
    DisabledIcon: Fusion.UsedAs<string>?,
    EnabledText: Fusion.UsedAs<string>?,
    DisabledText: Fusion.UsedAs<string>?,
    ShowText: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(56, 48),
    TextSize = 22,
    EnabledIcon = Images.Icons_26px.Check,
    DisabledIcon = Images.Icons_26px.Close,
    EnabledText = "Enabled",
    DisabledText = "Disabled",
    ShowText = false,
    Value = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:PrimaryButton(Utils.merge(props, {
        Icon = scope:Switch(props.Value)({
            Default = props.DisabledIcon,
            [true] = props.EnabledIcon
        }),
        Text = scope:Switch(props.ShowText)({
            [true] = scope:Switch(props.Value)({
                Default = props.DisabledText,
                [true] = props.EnabledText
            })
        }),
        Gradient = scope:Switch(props.Value)({
            Default = Colors.Gradients.Red,
            [true] = Colors.Gradients.Green
        })
    }))
end
