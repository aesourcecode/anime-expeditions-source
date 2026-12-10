local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GameUnitBuffsProcessor = require(Package.Components.Processors.GameUnit.GameUnitBuffs)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    TextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat)
}

type Properties = StyledBlock.Properties & {
    BuffStates: GameUnitBuffsProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Padding = UDim.new(0, 6),
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local buffStates = props.BuffStates

    -- States

    -- Styling
    local gradient = Colors.Gradients.Purple

    return scope:StyledBlock(Utils.merge(props, {
        Name = "",
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 1)
            },
            Name = scope:StyledBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6)
                    },
                    StatIcon = scope:Computed(function(use, scope: typeof(scope))
                        if use(buffStates.HasStatIcon) then
                            return scope:Icon_26px({
                                Size = UDim2.fromOffset(18, 18),
                                Icon = buffStates.StatIcon,

                                [Children] = scope:New "UIGradient" {
                                    Color = buffStates.StatGradient,
                                    Rotation = 90
                                }
                            })
                        end
                    end),
                    StatName = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = buffStates.DisplayName,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = buffStates.StatGradient,
                            Keypoints = 3
                        }),
                        GradientRotation = 0,
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextWrapped = true,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    TimeLeft = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local timeLeft = use(buffStates.TimeLeft)
                            if timeLeft then
                                if timeLeft > 0 then
                                    return `{Utils.formatTime(timeLeft, 2, "Short")} Left`
                                end
                                return "Ending..."
                            end
                            return "Permanent"
                        end),
                        TextSize = 18,
                        TextTransparency = 0.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 20
                    })
                },
                Styling = scope:RoundFrame({
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = props.CornerRadius,
                    CornerPosition = Vector2.new(0.5, 0)
                })
            }),
            Description = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local source = use(buffStates.Source)
                            local formattedValue = use(buffStates.FormattedValue)
                            local duration = use(buffStates.Duration)
                            local buffColor = use(buffStates.BuffColor)
                            local statName = use(buffStates.StatDisplayName)

                            local valueText =
                                Utils.color(Utils.transparency(Utils.weight(formattedValue, "ExtraBold"), 0), buffColor)
                            local statText = Utils.transparency(Utils.weight(statName, "Bold"), 0)
                            local output = `Receiving {valueText} {statText}`

                            if source then
                                local sourceText = Utils.transparency(Utils.weight(source, "Bold"), 0.5)
                                output ..= ` from {sourceText}`
                            end
                            if duration then
                                local durationText =
                                    Utils.transparency(Utils.weight(Utils.formatTime(duration, 2, "Short"), "Bold"), 0)
                                output ..= ` for {durationText}`
                            end
                            return output .. "."
                        end),
                        TextSize = 18,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextWrapped = true,
                        Processors = TextProcessors.Unit
                    })
                }
            }),
            Footer = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 100,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 4),
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4)
                    },
                    ProgressBar = scope:New "Frame" {
                        Size = scope:Spring(
                            scope:Computed(function(use, scope: typeof(scope))
                                local timeLeft = use(buffStates.TimeLeft) or 0
                                local duration = use(buffStates.Duration) or 1
                                local alpha = timeLeft / duration
                                return UDim2.new(alpha, 0, 0, 3)
                            end),
                            15
                        ),
                        BackgroundColor3 = Colors.White,
                        BackgroundTransparency = 0.25,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            }
                        }
                    }
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }
        },
        Overlay = {
            props.Overlay,

            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius
            }),
            scope:Stroke({
                Thickness = 2,
                Color = Colors.Black,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
