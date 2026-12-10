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
    Stroke = require(Package.Components.Base.Stroke),
    UICorner = require(Package.Components.Base.UICorner),
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

export type Properties = StyledBlock.Properties & {
    StrokeThickness: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.WaterShadow,
    StrokeColor = Colors.WaterDark,
    BackgroundTransparency = 0,
    StrokeTransparency = 0,
    StrokeThickness = 2,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props)
            }
        },
        OuterStroke = scope:Stroke({
            Thickness = props.StrokeThickness,
            Color = props.StrokeColor,
            Transparency = props.StrokeTransparency,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = 10
        }),
        InnerStroke = scope:Stroke({
            Thickness = props.StrokeThickness,
            Inset = props.StrokeThickness,
            Color = props.BackgroundColor3,
            Transparency = props.StrokeTransparency,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = 10
        })
    }
end
