local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    UICorner = require(Package.Components.Base.UICorner),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Noise = require(Package.Components.Patterns.Noise),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

export type Properties = StyledBlock.Properties & {
    StrokeThickness: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.PaperShadow,
    StrokeColor = Colors.PaperShadow,
    BackgroundTransparency = 0,
    StrokeTransparency = 0,
    StrokeThickness = 2,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:Frame({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = scope:Lerp(0.5, 1, props.BackgroundTransparency),
            BackgroundColor3 = props.BackgroundColor3,
            ClipsDescendants = true,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Transparency = NumberSequence.new(0.5, 0),
                    Rotation = 90
                },
                scope:SoftGlow({
                    Size = UDim2.fromScale(2, 2),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageColor3 = props.BackgroundColor3,
                    ImageTransparency = props.BackgroundTransparency
                })
            }
        }),
        InnerStroke = scope:Stroke({
            Thickness = props.StrokeThickness,
            Inset = props.StrokeThickness,
            Color = props.StrokeColor,
            Transparency = props.StrokeTransparency,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = 10
        }),
        InnerStroke2 = scope:Stroke({
            Thickness = 4,
            Inset = 4 + props.StrokeThickness,
            Color = props.StrokeColor,
            Transparency = scope:Lerp(0.8, 1, props.StrokeTransparency),
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = 10
        })
    }
end
