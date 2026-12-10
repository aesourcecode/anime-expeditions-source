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
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.Black,
    StrokeColor = Colors.DarkGray,
    BackgroundTransparency = 0,
    StrokeTransparency = 0,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local _hasGradient = scope:IsValid(props.Gradient, "ColorSequence")

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -110,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            },
            -- scope:ShineDecal { Size = UDim2.fromScale(1, 1), ImageColor3 =
            -- props.StrokeColor, ImageTransparency = props.BackgroundTransparency, ZIndex =
            -- -110,

            --  [Children] = { scope:New "UICorner" { CornerRadius = props.CornerRadius,
            --  }, scope:New "UIGradient" { Transparency = NumberSequence.new(0, 1),
            --  Rotation = 90, }, }, },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = props.StrokeColor,
                Transparency = scope:Lerp(0.5, 1, props.StrokeTransparency),
                CornerRadius = props.CornerRadius,
                ZIndex = -100
            }),
            scope:Stroke({
                Thickness = 2,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius,
                ZIndex = -100
            })
        }
    }))
end
