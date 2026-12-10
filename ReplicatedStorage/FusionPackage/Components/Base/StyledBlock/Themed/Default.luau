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
    WheelDesign = require(Package.Components.Decals.WheelDesign)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ThemeAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    ThemeAlignment = Enum.HorizontalAlignment.Right,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasGradient = scope:IsValid(props.Gradient)
    local transparencyGradient = scope:Switch(props.ThemeAlignment)({
        [Enum.HorizontalAlignment.Left] = NumberSequence.new(0, 1),
        [Enum.HorizontalAlignment.Right] = NumberSequence.new(1, 0)
    })

    return {
        scope:New "Frame" {
            Size = UDim2.new(1, 64, 1, 0),
            Position = scope:Switch(props.ThemeAlignment)({
                [Enum.HorizontalAlignment.Left] = UDim2.fromScale(0, 0),
                [Enum.HorizontalAlignment.Right] = UDim2.fromScale(1, 0)
            }),
            AnchorPoint = scope:Switch(props.ThemeAlignment)({
                [Enum.HorizontalAlignment.Left] = Vector2.zero,
                [Enum.HorizontalAlignment.Right] = Vector2.xAxis
            }),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Transparency = transparencyGradient
                },
                Decal = scope:WheelDesign({
                    Size = UDim2.fromScale(1, 1),
                    ImageTransparency = scope:Switch(hasGradient)({
                        [false] = 0.9,
                        [true] = 0.8
                    }),

                    [Children] = {
                        scope:UICorner(props),

                        scope:New "UIGradient" {
                            Color = props.Gradient,
                            Transparency = transparencyGradient
                        }
                    }
                }),
                scope:Stroke({
                    Thickness = 4,
                    Inset = 4,
                    Transparency = props.BackgroundTransparency,
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10,

                    [Children] = {
                        scope:New "UIGradient" {
                            Transparency = transparencyGradient
                        }
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    Color = Colors.White,
                    Transparency = scope:Switch(hasGradient)({
                        [false] = 0.85,
                        [true] = 0.7
                    }),
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = props.Gradient,
                            Transparency = transparencyGradient
                        }
                    }
                })
            }
        }
    }
end
