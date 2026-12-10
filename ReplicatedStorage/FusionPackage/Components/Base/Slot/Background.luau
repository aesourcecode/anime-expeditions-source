local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StaticShine = require(Package.Components.Effects.StaticShine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex or 100,

        [Children] = {
            props[Children],

            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1.32, 1.32),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = "rbxassetid://106177749732532",
                ZIndex = 1,

                [Children] = {
                    Gradient = scope:New "UIGradient" {
                        Color = scope:ScrollingGradient({
                            ColorSequence = props.Gradient
                        }),
                        Rotation = 45
                    }
                }
            },
            BlackStroke = scope:Stroke({
                Thickness = 2.5,
                Inset = 2,
                CornerRadius = Constants.CornerRadius.Slot,
                Transparency = 0.25,
                ZIndex = 2
            })
        }
    }
end
