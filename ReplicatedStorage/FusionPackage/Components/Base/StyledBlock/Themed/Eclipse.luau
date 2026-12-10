local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    UIStroke = require(Package.Components.Base.UIStroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    UICorner = require(Package.Components.Base.UICorner),
    WheelDesign = require(Package.Components.Decals.WheelDesign)
}

type Properties = StyledBlock.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    BackgroundTransparency = 0,
    StrokeTransparency = 0,
    CornerRadius = UDim.new(0, 8),
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:Image({
            Size = UDim2.fromScale(2, 2),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = "rbxassetid://113064863945222",
            ImageTransparency = props.BackgroundTransparency,
            ImageGradient = props.Gradient,
            GradientRotation = props.GradientRotation,
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(42, 42, 158, 158),

            [Children] = {
                scope:New "UIScale" {
                    Scale = 0.5
                }
            }
        }),
        scope:Image({
            Size = UDim2.fromOffset(20, 20),
            Position = UDim2.new(0, 1, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = "rbxassetid://82366364365235",
            ImageTransparency = props.BackgroundTransparency,
            ImageGradient = props.Gradient,
            GradientRotation = props.GradientRotation,
            ScaleType = Enum.ScaleType.Fit
        }),
        scope:Image({
            Size = UDim2.fromOffset(20, 20),
            Position = UDim2.new(1, -1, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = "rbxassetid://82366364365235",
            ImageTransparency = props.BackgroundTransparency,
            ImageGradient = props.Gradient,
            GradientRotation = props.GradientRotation,
            ScaleType = Enum.ScaleType.Fit
        })
    }
end
