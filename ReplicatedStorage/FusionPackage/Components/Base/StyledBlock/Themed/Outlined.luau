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
    BackgroundTransparency: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    BackgroundTransparency = 0.25,
    StrokeTransparency = 0.5,
    CornerRadius = UDim.new(0, 8),
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasGradient = scope:IsValid(props.Gradient)
    local halfStrokeTransparency = scope:Lerp(0.5, 1, props.StrokeTransparency)

    return {
        scope:New "Frame" {
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.fromScale(1, 0),
            AnchorPoint = Vector2.xAxis,
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props),

                scope:Stroke({
                    Inset = 2,
                    Thickness = 2,
                    Transparency = props.StrokeTransparency,
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10
                }),
                scope:Stroke({
                    Inset = 4,
                    Thickness = 4,
                    Transparency = halfStrokeTransparency,
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10
                }),
                scope:Stroke({
                    Thickness = 2,
                    Color = Colors.White,
                    Transparency = scope:Switch(hasGradient)({
                        [false] = scope:Lerp(0.65, 1, props.StrokeTransparency),
                        [true] = halfStrokeTransparency
                    }),
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient
                    }
                }),
                scope:New "Frame" {
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundTransparency = scope:Lerp(0.65, 1, props.BackgroundTransparency),

                    [Children] = {
                        scope:UICorner(props),

                        scope:New "UIGradient" {
                            Color = props.Gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = props.GradientRotation
                        }
                    }
                }
            }
        }
    }
end
