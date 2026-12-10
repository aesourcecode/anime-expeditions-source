local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = ThemedBlock.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 26),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16 + 24)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(48, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Rank",
                TextSize = 16,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextXAlignment = Enum.TextXAlignment.Left
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Participant",
                TextSize = 16,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(48, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Score",
                TextSize = 16,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextXAlignment = Enum.TextXAlignment.Right,
                LayoutOrder = 20
            })
        }
    }))
end
