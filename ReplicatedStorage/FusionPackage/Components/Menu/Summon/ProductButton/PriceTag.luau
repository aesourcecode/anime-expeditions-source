local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Price: Fusion.UsedAs<number>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

local CORNER_RADIUS = UDim.new(1, 0)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:Block({
        Size = props.Size or UDim2.fromOffset(0, 24),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 0.5,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        ZIndex = props.ZIndex,

        VerticalAlignment = Enum.VerticalAlignment.Center,

        [Children] = {
            props[Children],

            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local price = use(props.Price)
                    if type(price) == "number" then
                        return `{Utils.formatNumber(price)}`
                    end
                    return "???"
                end),
                TextSize = 16,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                [Children] = scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16)
                }
            }),
            Styling = {
                scope:New "UICorner" {
                    CornerRadius = CORNER_RADIUS
                },
                scope:New "UIGradient" {
                    Color = scope:ScrollingGradient({
                        ColorSequence = props.Gradient
                    })
                },
                Strokes = scope:Sizeless({
                    [Children] = {
                        Outer = scope:Stroke({
                            Thickness = 2,
                            Transparency = 0.15,
                            CornerRadius = CORNER_RADIUS
                        }),
                        Inner = scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.White,
                            Transparency = 0.5,
                            CornerRadius = CORNER_RADIUS,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = props.Gradient
                                })
                            }
                        })
                    }
                })
            }
        }
    })
end
