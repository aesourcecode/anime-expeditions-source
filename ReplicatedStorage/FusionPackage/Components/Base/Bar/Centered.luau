--[[

Centered

A bar that fills from its middle. A positive Progress, up to 1, fills to the right with
PositiveGradient; a negative one, down to -1, fills to the left with NegativeGradient. A
tick marks zero, and Text sits over the bar like a labeled bar's.

--]]

const Package = script:FindFirstAncestor("FusionPackage")

const Colors = require(Package.Colors)
const Fusion = require("@packages/Fusion")
const Keys = require(Package.Keys)
const State = require(Package.State)
const Children = Fusion.Children
const innerScope = Fusion.innerScope

const Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    Progress: Fusion.UsedAs<number>,
    PositiveGradient: Fusion.UsedAs<ColorSequence>,
    NegativeGradient: Fusion.UsedAs<ColorSequence>,
    Text: Fusion.UsedAs<string>?,
    TextSize: number?,
    FontFace: Fusion.UsedAs<Font>?,
    BarHeight: number?,
    LayoutOrder: Fusion.UsedAs<number>?,

    [any]: any
}

const DEFAULT_BAR_HEIGHT = 12
const DEFAULT_TEXT_SIZE = 20
const TEXT_OVERHANG = 0.3

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)

    const barHeight = props.BarHeight or DEFAULT_BAR_HEIGHT
    const textSize = props.TextSize or DEFAULT_TEXT_SIZE

    const progress = scope:Spring(
        scope:Computed(function(use, _scope: typeof(scope))
            return math.clamp(use(props.Progress) or 0, -1, 1)
        end),
        20
    )

    const function fill(direction: number, gradient: Fusion.UsedAs<ColorSequence>)
        return scope:New "Frame" {
            AnchorPoint = Vector2.new(if direction > 0 then 0 else 1, 0),
            Position = UDim2.fromScale(0.5, 0),
            Size = scope:Computed(function(use, _scope: typeof(scope))
                return UDim2.fromScale(math.max(use(progress) * direction, 0) / 2, 1)
            end),
            BackgroundColor3 = Colors.White,
            BorderSizePixel = 0,

            [Children] = {
                scope:New "UIGradient" {
                    Color = gradient,
                    Rotation = if direction > 0 then 0 else 180
                }
            }
        }
    end

    return scope:New "Frame" {
        Size = UDim2.new(1, 0, 0, barHeight + textSize * TEXT_OVERHANG),
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            Track = scope:New "Frame" {
                Size = UDim2.new(1, 4, 0, barHeight + 4),
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.15,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    Fill = scope:New "CanvasGroup" {
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            },
                            Negative = fill(-1, props.NegativeGradient),
                            Positive = fill(1, props.PositiveGradient),
                            Zero = scope:New "Frame" {
                                Size = UDim2.new(0, 2, 1, 0),
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.15,
                                BorderSizePixel = 0,
                                ZIndex = 5
                            }
                        }
                    }
                }
            },
            Label = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = UDim2.new(0.5, 0, 1, -barHeight),
                AnchorPoint = Vector2.new(0.5, 0.7),
                Text = props.Text,
                TextSize = textSize,
                FontFace = props.FontFace or Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                ZIndex = 10
            })
        }
    }
end
