local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}
export type Properties = TitleProcessor.Properties & {
    TitleStates: TitleProcessor.State?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Detailed: Fusion.UsedAs<boolean>?,
    HideInnerStroke: boolean? -- for titles with their own border image: no stroke, fill covers the whole label
}
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)
    local strokeInset = if props.HideInnerStroke then 0 else 3

    return {
        props[Children],

        InnerStroke = if props.HideInnerStroke
            then nil
            else scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = titleStates.AssetGradient,
                        Rotation = 90
                    }
                }
            }),
        Fill = scope:Frame({
            Size = UDim2.new(1, -strokeInset * 2, 1, -strokeInset * 2),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 0,
            ZIndex = 10,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius - UDim.new(0, strokeInset)
                },
                scope:New "UIGradient" {
                    Color = titleStates.FillGradient,
                    Rotation = 90
                }
            }
        }),
        OuterStroke = scope:Frame({
            Size = UDim2.new(1, 4, 1, 4),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 0,
            BackgroundColor3 = Colors.Black,
            ZIndex = -10,

            [Children] = scope:New "UICorner" {
                CornerRadius = props.CornerRadius + UDim.new(0, 2)
            }
        })
    }
end
