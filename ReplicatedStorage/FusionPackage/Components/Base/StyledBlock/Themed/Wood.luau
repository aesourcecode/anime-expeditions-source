local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    UICorner = require(Package.Components.Base.UICorner),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Noise = require(Package.Components.Patterns.Noise)
}
export type Properties = StyledBlock.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.White,
    Gradient = Colors.Gradients.GeoBrown,
    CornerRadius = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0,
            ZIndex = -100,

            [Children] = {
                scope:UICorner(props)
            }
        },
        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.25,
            BackgroundColor3 = props.BackgroundColor3,
            ZIndex = -100,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new(0, 0.5),
                    Rotation = 90
                }
            }
        },
        scope:Image({
            Size = UDim2.fromScale(1, 1),
            Image = Images.VignetteOverlay,
            ImageColor3 = Colors.Black,
            ImageTransparency = 0,
            ScaleType = Enum.ScaleType.Stretch,
            ZIndex = -100,

            [Children] = {
                scope:UICorner(props)
            }
        }),
        Shadow = scope:New "ImageLabel" {
            Size = UDim2.fromScale(1.75, 1.75),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = Images.SoftGlow,
            ImageColor3 = Colors.Black,
            ImageTransparency = 0.25,
            ZIndex = -100
        },
        scope:Noise({
            Size = UDim2.fromScale(1, 1),
            ImageTransparency = 0.75,
            ImageColor3 = props.BackgroundColor3,
            ZIndex = -90,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new(0, 0.75),
                    Rotation = 90
                }
            }
        }),
        scope:Stroke({
            Thickness = 4,
            Transparency = 0.75,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = -90
        }),
        scope:Stroke({
            Thickness = 4,
            Inset = 4,
            Transparency = 0.25,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = -90
        }),
        scope:Stroke({
            Thickness = 2,
            Inset = 4,
            Transparency = 0.5,
            Color = props.BackgroundColor3,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = -90,

            [Children] = scope:New "UIGradient" {
                Color = props.Gradient,
                Transparency = NumberSequence.new(0, 1),
                Rotation = 90
            }
        }),
        scope:Stroke({
            Thickness = 2,
            Inset = 6,
            Transparency = 0.85,
            Color = props.BackgroundColor3,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = -90,

            [Children] = scope:New "UIGradient" {
                Color = props.Gradient,
                Transparency = NumberSequence.new(0, 1),
                Rotation = 90
            }
        })
    }
end
