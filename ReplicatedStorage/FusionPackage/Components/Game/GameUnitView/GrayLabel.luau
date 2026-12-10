local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block)
}

type Properties = StyledBlock.Properties & {
    Text: Fusion.UsedAs<string?>,
    Label: Fusion.UsedAs<string?>,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 36),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Text = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Text,
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            })
        },
        Overlay = {
            Label = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = props.Label,
                TextSize = 16,
                TextColor3 = Colors.Gray,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                StrokeThickness = 3
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.5,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Transparency = 0.9,
                Color = Colors.White,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
