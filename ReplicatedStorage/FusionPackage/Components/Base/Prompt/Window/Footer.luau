local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
}

type Properties = ThemedBlock.Properties & {
    ContentPadding: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    HorizontalFlex = Enum.UIFlexAlignment.Fill,

    ContentPadding = UDim.new(0, 8),
    BottmLeftRadius = Constants.CornerRadius.Prompt,
    BottomRightRadius = Constants.CornerRadius.Prompt,
    Theme = "Color",
    BackgroundColor3 = Colors.DarkerGray,
    LayoutOrder = 100
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:ThemedBlock(Utils.merge(props, {
        Padding = props.ContentPadding,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = props.ContentPadding,
                PaddingBottom = props.ContentPadding,
                PaddingLeft = props.ContentPadding,
                PaddingRight = props.ContentPadding
            }
        }
    }))
end
