local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StatGradeText = require(Package.Components.Labels.StatGradeText),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PotentialGradient = require(Package.Components.Processors.Colors.PotentialGradient)
}

type Properties = Block.Properties & {
    Potential: Fusion.UsedAs<string>?,
    Range: Fusion.UsedAs<number>?,
    Value: Fusion.UsedAs<number>?,
    Stat: Fusion.UsedAs<string>?,

    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    TextSize: Fusion.UsedAs<number>?,
    TextTransparency: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,
    LayoutOrder: Fusion.UsedAs<number>?,

    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(44, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(0, 4)
}

return function(scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local potentialGradient = scope:PotentialGradient(props)
    local isNegative = scope:Switch(props.Stat)(Constants.NegativeStats)

    local displayValue = scope:Computed(function(use)
        local value = use(props.Value) or 0
        -- local isNegative = use(isNegative)

        -- if isNegative then value *= -1 end
        return value
    end)
    local prefix = scope:Computed(function(use, scope: typeof(scope))
        local displayValue = use(displayValue)
        return if displayValue > 0 then "+" else ""
    end)

    local isSpecialGradient = scope:Computed(function(use, scope: typeof(scope))
        local potentialGradient: ColorSequence = use(potentialGradient)
        local keypoints = potentialGradient.Keypoints
        return keypoints[1].Value ~= keypoints[2].Value
    end)

    return scope:Block(Utils.merge(props, {
        [Keys.Tooltip] = scope:Output(string.format, "%s%.1f%%", prefix, displayValue),
        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

        [Children] = {
            scope:Block({
                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4)
                    },
                    scope:StatGradeText({
                        Potential = props.Potential,
                        Range = props.Range,
                        Value = props.Value,
                        Stat = props.Stat,
                        TextSize = props.TextSize
                    })
                }
            }),
            Styling = scope:Sizeless({
                ZIndex = -100,

                [Children] = {
                    scope:Stroke({
                        Thickness = 2,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = scope:Computed(function(use, scope: typeof(scope))
                            return if use(isSpecialGradient) then 0.5 else 0.8
                        end),
                        CornerRadius = props.CornerRadius,
                        ZIndex = 15,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = potentialGradient,
                                    Keypoints = 3
                                }),
                                -- Transparency = NumberSequence.new({
                                -- NumberSequenceKeypoint.new(0, 0),
                                -- NumberSequenceKeypoint.new(0.5, 0.75),
                                -- NumberSequenceKeypoint.new(1, 0), }),
                                Rotation = 45
                            }
                        }
                    }),

                    Special = scope:Computed(function(use, scope: typeof(scope))
                        if use(isSpecialGradient) then
                            return {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.White,
                                    BackgroundTransparency = 0.5,
                                    ZIndex = 5,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = scope:ScrollingGradient({
                                                ColorSequence = potentialGradient,
                                                Keypoints = 3
                                            }),
                                            Transparency = NumberSequence.new(1, 0),
                                            Rotation = 90
                                        },
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        }
                                    }
                                }
                            }
                        end
                    end)
                }
            })
        }
    }))
end
