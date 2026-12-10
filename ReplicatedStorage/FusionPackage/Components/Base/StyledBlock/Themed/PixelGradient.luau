local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    UIStroke = require(Package.Components.Base.UIStroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    UICorner = require(Package.Components.Base.UICorner),
    PixelHalftone = require(Package.Components.Patterns.PixelHalftone)
}

type Properties = StyledBlock.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    BackgroundTransparency = 0,
    BackgroundColor3 = Colors.Gray,
    StrokeTransparency = 0,
    CornerRadius = UDim.new(0, 8),
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local _hasGradient = scope:IsValid(props.Gradient)
    local _halfStrokeTransparency = scope:Lerp(0.5, 1, props.StrokeTransparency)
    local darkGradient = scope:Output(Utils.overlay, props.Gradient, Colors.Black, 0.5)

    return {
        scope:Frame({
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Color = darkGradient,
                    Rotation = -90
                },
                scope:UIStroke({
                    Thickness = 2,
                    BorderOffset = UDim.new(0, -2),
                    Color = Colors.White,
                    Transparency = props.StrokeTransparency,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient,
                        Rotation = 90
                    }
                }),
                scope:UIStroke({
                    Thickness = 2,
                    Color = Colors.DarkGray:Lerp(Colors.Gray, 0.5),
                    Transparency = props.StrokeTransparency,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient,
                        Rotation = 90
                    }
                })
            }
        }),
        scope:Frame({
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.White,
            BackgroundTransparency = props.BackgroundTransparency,
            ZIndex = 5,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                },
                scope:PixelHalftone({
                    Size = UDim2.fromScale(1, 1),
                    ImageGradient = props.Gradient,
                    ImageTransparency = props.BackgroundTransparency,
                    CornerRadius = props.CornerRadius
                })
            }
        })
    }
end
