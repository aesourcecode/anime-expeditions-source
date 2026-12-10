local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}
type Properties = StyledBlock.Properties & {
    CornerRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 40),
    AutomaticSize = Enum.AutomaticSize.None,
    BackgroundColor3 = Colors.Black,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = Constants.CornerRadius.Tooltip,
    LayoutOrder = 100
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 2),
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            scope:Icon_26px({
                Icon = Images.Icons_26px.LeftMouseButton
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = `View Obtainment Methods`,
                TextSize = 18,
                TextTransparency = 0.25,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        },
        Styling = {
            scope:RoundFrame({
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = 0.5,
                CornerRadius = props.CornerRadius,
                CornerPosition = Vector2.new(0.5, 1)
            })
        }
    }))
end
