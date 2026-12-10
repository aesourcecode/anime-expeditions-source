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
    CrowDecal = require(Package.Components.Decals.CrowDecal)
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

    return {
        scope:New "Frame" {
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.fromScale(1, 0),
            AnchorPoint = Vector2.xAxis,
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0,

            [Children] = {
                scope:UICorner(props),

                scope:Stroke({
                    Inset = 2,
                    Thickness = 2,
                    Transparency = 0.5,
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
                    Transparency = 0.75,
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
                        [false] = 0.85,
                        [true] = 0.75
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
                    BackgroundTransparency = 0.75,

                    [Children] = {
                        scope:UICorner(props),

                        scope:New "UIGradient" {
                            Color = props.Gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    }
                },
                Decal = scope:CrowDecal({
                    Size = UDim2.fromScale(1, 1),
                    ImageTransparency = 0.75,
                    ImageGradient = props.Gradient,
                    GradientRotation = 90,
                    GradientTransparency = NumberSequence.new(1, 0),
                    RandomMirroring = Vector2.xAxis,
                    ZIndex = -100
                })
            }
        }
    }
end
