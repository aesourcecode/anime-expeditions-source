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
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ShineDecal = require(Package.Components.Decals.ShineDecal)
}

export type Properties = StyledBlock.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    StrokeColor: Fusion.UsedAs<Color3>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    StrokeColor = Colors.White,
    BackgroundTransparency = 0,
    StrokeTransparency = 0.75,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -110,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            },
            scope:ShineDecal({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.75,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = props.Gradient
                    }
                }
            })
        },
        Overlay = {
            props.Overlay,

            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = props.StrokeColor,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius,
                ZIndex = -100,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient
                }
            }),
            scope:Stroke({
                Thickness = 6,
                Inset = 6,
                Color = props.StrokeColor,
                Transparency = scope:Lerp(1, props.StrokeTransparency, 0.5),
                CornerRadius = props.CornerRadius,
                ZIndex = -100,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient
                }
            })
        }
    }))
end
