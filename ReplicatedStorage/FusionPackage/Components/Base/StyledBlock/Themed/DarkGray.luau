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
    UIStroke = require(Package.Components.Base.UIStroke),
    UICorner = require(Package.Components.Base.UICorner),
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

export type Properties = StyledBlock.Properties & {
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    LineJoinMode: Fusion.UsedAs<Enum.LineJoinMode>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.DarkerGray,
    StrokeColor = Colors.DarkGray,
    BackgroundTransparency = 0,
    StrokeTransparency = 0.25,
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

                scope:UIStroke({
                    Thickness = 2,
                    BorderOffset = UDim.new(0, -2),
                    Color = props.StrokeColor,
                    Transparency = props.StrokeTransparency,
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    LineJoinMode = props.LineJoinMode,
                    ZIndex = -100
                }),
                scope:UIStroke({
                    Thickness = 2,
                    Transparency = props.StrokeTransparency,
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    LineJoinMode = props.LineJoinMode,
                    ZIndex = -100
                })
            }
        }
    }
end
