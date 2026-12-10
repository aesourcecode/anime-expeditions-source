local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>,
    AnchorPoint: Fusion.UsedAs<Vector2>,
    Color: Fusion.UsedAs<Color3>?,
    ZIndex: Fusion.UsedAs<number>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Active: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:PrimaryButton({
        Size = props.Size or UDim2.fromOffset(56, 56),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Gradient = Colors.Gradients.Red,
        CornerRadius = UDim.new(1, 0),
        StrokeThickness = 3,
        Icon = Images.Icons_26px.Close,
        ZIndex = props.ZIndex,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        Interactable = props.Interactable,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {
                AspectRatio = 1
            }
        }
    })
end
