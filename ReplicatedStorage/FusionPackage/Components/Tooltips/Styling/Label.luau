local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

export type Properties = StyledBlock.Properties & {
    Text: Fusion.UsedAs<string>,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Vertical,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 4),
    TextSize = 18
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4)
            },
            Label = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Text,
                TextSize = props.TextSize,
                TextTransparency = 0.25,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.25,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                CornerRadius = props.CornerRadius
            }),
            scope:Stroke({
                Thickness = 2,
                Transparency = 0.95,
                Color = Colors.White,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
