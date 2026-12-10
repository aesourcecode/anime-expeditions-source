local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    CheckBoxButton = require(Package.Components.Base.Button.CheckBox)
}

type Properties = {
    Value: Fusion.UsedAs<boolean>?,
    OnChange: (newValue: boolean) -> nil,

    [any]: any
}

local _CORNER_RADIUS = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:Block({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.None,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIAspectRatioConstraint" {},
            scope:New "UIFlexItem" {
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            },
            scope:CheckBoxButton({
                Gradient = scope:Computed(function(use, scope: typeof(scope))
                    return if use(props.Value) then Colors.Gradients.Green else Colors.Gradients.Red
                end),
                Enabled = props.Value,

                [OnEvent("Activated")] = function()
                    props.OnChange(not peek(props.Value))
                end
            })
        }
    })
end
