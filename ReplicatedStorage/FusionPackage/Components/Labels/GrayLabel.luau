local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Text: Fusion.UsedAs<string>,
    TextSize: Fusion.UsedAs<number>?,
    TextGradient: Fusion.UsedAs<ColorSequence>?,
    Padding: Fusion.UsedAs<UDim>?,
    DirectChildren: Fusion.Child?,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local hasText = scope:IsValid(props.Text, "string")

    return scope:Block({
        Size = props.Size or UDim2.new(1, 0, 0, 0),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 0,
        BackgroundColor3 = Colors.DarkerGray,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props.DirectChildren,

            scope:New "UICorner" {
                CornerRadius = CORNER_RADIUS
            },

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = props.Padding or UDim.new(0, 16),

                [Children] = {
                    props[Children],

                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16)
                    },
                    Label = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasText) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.Text,
                                TextSize = props.TextSize or 18,
                                TextGradient = props.TextGradient,
                                TextTransparency = 0.25,
                                FontFace = props.FontFace or Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = -10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        end
                    end)
                }
            }),

            Styling = scope:Sizeless({
                ZIndex = -100,

                [Children] = {
                    Inner = scope:Stroke({
                        Inset = 2,
                        Thickness = 2,
                        Color = Colors.White,
                        Transparency = 0.9,
                        CornerRadius = CORNER_RADIUS
                    }),
                    Outer = scope:Stroke({
                        Thickness = 2,
                        CornerRadius = CORNER_RADIUS
                    })
                }
            })
        }
    })
end
