local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = StyledBlock.Properties & StyledTextLabel.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    VerticalPadding: Fusion.UsedAs<UDim>?,
    HorizontalPadding: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    Gradient = Colors.Gradients.White,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    CornerRadius = UDim.new(1, 0),
    Padding = UDim.new(0, 12),
    ZIndex = 10,

    TextSize = 16,
    -- TextGradient = Colors.Gradients.White,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
    RichText = false
}

return function(scope: typeof(Fusion.scoped()), props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local _gradient = scope:Fallback(props.Gradient, DefaultProperties.Gradient)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = props.HorizontalPadding or UDim.new(0, 10),
                PaddingRight = props.HorizontalPadding or UDim.new(0, 10),
                PaddingTop = props.VerticalPadding or UDim.new(0, 3),
                PaddingBottom = props.VerticalPadding or UDim.new(0, 3)
            },
            scope:StyledTextLabel(Utils.merge(props, {
                BackgroundTransparency = 1,
                StrokeThickness = 0
            }))
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }
            -- scope:New "Frame" { Size = UDim2.new(1, -6, 1, -6), Position =
            -- UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(0.15, 0.15, 0.15),
            -- BackgroundTransparency = props.BackgroundTransparency, ZIndex = 10,

            --  [Children] = { scope:New "UICorner" { CornerRadius = props.CornerRadius,
            --  }, scope:New "UIGradient" { Color = gradient, }, }, },
        }
    }))
end
