local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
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

export type Properties = {
    BackgroundTransparency: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    BackgroundTransparency = 0.5,
    TransparencyGradient = NumberSequence.new(0),
    BackgroundColor3 = Colors.Black,
    StrokeTransparency = 0.5,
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
            ZIndex = -110,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Transparency = props.TransparencyGradient
                }
            }
        },
        scope:Stroke({
            Thickness = props.StrokeThickness,
            Inset = props.StrokeThickness,
            Color = props.BackgroundColor3,
            Transparency = props.StrokeTransparency,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius,
            ZIndex = -100,

            [Children] = scope:New "UIGradient" {
                Transparency = props.TransparencyGradient
            }
        })
    }
end
