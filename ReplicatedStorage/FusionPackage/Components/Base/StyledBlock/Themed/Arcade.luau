local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    UICorner = require(Package.Components.Base.UICorner),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Checkered = require(Package.Components.Patterns.Checkered)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasGradient = scope:IsValid(props.Gradient)
    local intro = scope:Intro(12)

    return {
        Fill = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = Colors.Black,

            [Children] = {
                scope:New "UIGradient" {}
            }
        },
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = scope:Lerp(1, 0.75, intro),
            Gradient = props.Gradient,
            Lifetime = 1.5,
            Rotation = -90,
            ZIndex = 2
        }),
        Pattern = scope:Checkered({
            Size = UDim2.fromScale(1, 1),
            ImageColor3 = Colors.White,
            ImageTransparency = scope:Switch(hasGradient)({
                [false] = 0.9,
                [true] = 0.8
            }),
            ZIndex = 5,

            [Children] = {
                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            }
        }),
        LeftShine = scope:New "Frame" {
            Size = UDim2.new(0.5, 0, 0, 64),
            Position = UDim2.fromScale(0, 1),
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 0.75,
            ZIndex = 5,

            [Children] = {
                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.5, 1),
                        NumberSequenceKeypoint.new(0.501, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    }),
                    Rotation = 100
                }
            }
        },
        RightShine = scope:New "Frame" {
            Size = UDim2.new(0.5, 0, 0, 64),
            Position = UDim2.fromScale(1, 1),
            AnchorPoint = Vector2.new(1, 1),
            BackgroundTransparency = 0.75,
            ZIndex = 5,

            [Children] = {
                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.5, 1),
                        NumberSequenceKeypoint.new(0.501, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    }),
                    Rotation = 80
                }
            }
        },
        scope:Stroke({
            Thickness = 4,
            Inset = 4,
            Transparency = 0,
            ZIndex = 10,

            [Children] = {
                scope:New "UIGradient" {}
            }
        }),
        scope:Stroke({
            Thickness = 3,
            Color = Colors.White,
            Transparency = scope:Switch(hasGradient)({
                [false] = 0.75,
                [true] = 0.5
            }),
            ZIndex = 10,

            [Children] = {
                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.5, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    })
                }
            }
        }),
        scope:Stroke({
            Thickness = 4,
            Inset = 6,
            Color = Colors.White,
            Transparency = scope:Switch(hasGradient)({
                [false] = 0.95,
                [true] = 0.85
            }),
            LineJoinMode = Enum.LineJoinMode.Miter,
            ZIndex = 10,

            [Children] = {
                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.5, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    })
                }
            }
        })
    }
end
