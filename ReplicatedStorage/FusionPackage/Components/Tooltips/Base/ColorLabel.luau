local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Text: Fusion.UsedAs<string>,
    Color: Fusion.UsedAs<Color3>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:New "Frame" {
        Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = props.Color,
        BackgroundTransparency = 0.75,
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            scope:New "UIGradient" {
                Color = props.Gradient
            },
            scope:New "UICorner" {
                CornerRadius = UDim.new(1, 0)
            },
            scope:New "Folder" {
                [Children] = {
                    Inner = scope:Stroke({
                        Thickness = 3,
                        Inset = 3,
                        Transparency = 0.5,
                        Color = Colors.White,
                        CornerRadius = UDim.new(1, 0),

                        [Children] = scope:New "UIGradient" {
                            Color = props.Gradient
                        }
                    }),
                    Outer = scope:Stroke({
                        Thickness = 2,
                        Transparency = 0.25,
                        Color = Colors.Black,
                        CornerRadius = UDim.new(1, 0)
                    })
                }
            },
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Text,
                TextSize = 18,

                [Children] = scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16)
                }
            })
        }
    }
end
