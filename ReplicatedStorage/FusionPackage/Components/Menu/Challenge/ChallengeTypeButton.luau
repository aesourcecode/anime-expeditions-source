local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ChallengeTypeProcessor = require(Package.Components.Processors.Map.ChallengeType)
}

type Properties = {
    Type: Fusion.UsedAs<string>?,
    Selected: Fusion.UsedAs<boolean>?,
    DirectChildren: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local typeStates = scope:ChallengeTypeProcessor(props)
    local hasDailyLimit = scope:IsValid(typeStates.DailyLimit)

    -- Styling
    local _intro = scope:Intro(12)
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = typeStates.Gradient

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.new(1, 0, 0, 150),
        DisableScaling = true,
        Selected = props.Selected,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 18),
                        PaddingRight = UDim.new(0, 18),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Boost = scope:Computed(function(use, scope: typeof(scope))
                        if use(typeStates.IsWeekendEventActive) then
                            local boostAmount =
                                scope:KeyOf(Shared.Events, "WeekendEvent", "Boosts", "ChallengeRewardBoost")

                            return scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(string.format, "+%i%% Rewards!", boostAmount),
                                TextSize = 22,
                                TextGradient = scope:ScrollingGradient({
                                    ColorSequence = Colors.Gradients.Rainbow
                                })
                            })
                        end
                    end),
                    Type = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Output(string.format, "%s Challenge", typeStates.Type),
                        TextSize = 28,
                        TextGradient = gradient,
                        GradientRotation = 90
                    }),
                    Available = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Switch(typeStates.Available)({
                            [true] = "Rewards Available!",
                            [false] = "Unavailable"
                        }),
                        TextSize = 20,
                        TextTransparency = scope:Switch(typeStates.Available)({
                            [true] = 0.25,
                            [false] = 0.5
                        }),
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10
                    }),
                    DailyLimit = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasDailyLimit) and use(typeStates.IsDailyLimitShared) then
                            return {
                                Padding = scope:New "Frame" {
                                    Size = UDim2.fromOffset(0, 8),
                                    LayoutOrder = 15
                                },
                                scope:StyledIconLabel({
                                    Icon = Images.Icons_26px.Target,
                                    Label = "Daily Limit",
                                    Text = scope:Output(
                                        string.format,
                                        "%i / %i",
                                        typeStates.DailyAttemptsLeft,
                                        typeStates.DailyLimit
                                    ),
                                    Gradient = gradient,
                                    LayoutOrder = 20
                                })
                            }
                        end
                    end)
                },
                Styling = {
                    Fill = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.White,
                        BackgroundTransparency = scope:Switch(buttonStates.Selected)({
                            Default = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                            [true] = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring)
                        }),

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            },
                            Selection = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Selected) then
                                    return scope:Stroke({
                                        Thickness = 2,
                                        Inset = -2,
                                        Color = Colors.White,
                                        Transparency = 0.25,
                                        CornerRadius = props.CornerRadius
                                    })
                                end
                            end),
                            scope:HoverStroke({
                                Hovering = buttonStates.Hovering,
                                CornerRadius = props.CornerRadius
                            }),
                            scope:SoftGlow({
                                Size = UDim2.fromScale(2, 2),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = scope:Switch(buttonStates.Selected)({
                                    Default = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                                    [true] = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring)
                                }),

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }),
                            InnerStroke = scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.White,
                                Transparency = scope:Switch(buttonStates.Selected)({
                                    Default = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                                    [true] = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring)
                                }),
                                CornerRadius = props.CornerRadius,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Rotation = 90
                                    }
                                }
                            }),
                            scope:Stroke({
                                Thickness = 3,
                                Color = Colors.Black,
                                CornerRadius = props.CornerRadius,
                                ZIndex = -10
                            }),
                            Footer = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                ZIndex = 20,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8)
                                    },
                                    ResetTimer = scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 6),

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 6),
                                                PaddingRight = UDim.new(0, 6),
                                                PaddingTop = UDim.new(0, 4),
                                                PaddingBottom = UDim.new(0, 4)
                                            },
                                            scope:Icon_26px({
                                                Icon = Images.Icons_26px.Clock,
                                                ImageTransparency = 0.25
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:Output(
                                                    string.format,
                                                    "Resets in %s",
                                                    scope:Output(Utils.formatTimeHMS, typeStates.TimeUntilReset)
                                                ),
                                                TextSize = 20,
                                                TextTransparency = 0.25,
                                                TextWrapped = true,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                LayoutOrder = 10,

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            })
                                        },
                                        Styling = {
                                            Fill = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.Black,
                                                BackgroundTransparency = 0.25,

                                                [Children] = scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        }
                                    })
                                }
                            })
                        }
                    }
                }
            })
        }
    }))
end
