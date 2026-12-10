local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    QuestDecal = require(Package.Components.Decals.QuestDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    BuilderIconLabel = require(Package.Components.Labels.StyledIconLabel.Builder),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PinButton = require(Package.Components.Menu.Quests.PinButton)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    DisplayNameWidth: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Selected: Fusion.UsedAs<boolean>,
    ClaimDisabled: Fusion.UsedAs<boolean>?,

    OnClaim: ((category: string, questId: string) -> nil)?,
    OnPin: ((category: string, questId: string) -> nil)?,
    [any]: any
}

local Parameters = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local questStates = props.QuestStates
    local description = scope:Switch(questStates.Claimed)({
        Default = questStates.Description,
        [true] = "Quest Claimed!"
    })
    local resetTime = scope:KeyOf(questStates.CategoryStates.CategoryInfo, "ResetTime")
    local hasResetTime = scope:IsValid(resetTime)

    local isClaimable = scope:Computed(function(use, scope: typeof(scope))
        return not use(questStates.Claimed)
            and use(questStates.Completed)
            and not use(questStates.Locked)
            and not use(props.ClaimDisabled)
    end)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local backgroundEffect = scope:Value()

    local gradient = scope:Switch(questStates.Claimed)({
        Default = props.Gradient,
        [true] = Colors.Gradients.Grey
    })
    local darkGradient = scope:Output(Utils.overlay, gradient, Colors.Black, 0.5)

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.25,
            Gradient = darkGradient,
            Lifetime = 1,
            Rotation = 0,
            CornerRadius = props.CornerRadius,
            ZIndex = 4,
            Parent = backgroundEffect
        })
    end
    scope:Observer(props.Selected):onBind(function()
        if peek(props.Selected) then
            shine()
        end
    end)
    scope:Observer(questStates.Info):onBind(function()
        if peek(props.Selected) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase({
        Size = UDim2.new(1, 0, 0, 108),
        AnchorPoint = Vector2.zero,
        Selected = props.Selected,
        LayoutOrder = props.LayoutOrder,
        DisableScaling = true,
        Active = props.Active,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        Content = {
            scope:Block({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 6, 1, 12), buttonStates.Spring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                [Children] = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = scope:Lerp(UDim.new(0, 24), UDim.new(0, 56), buttonStates.SelectionSpring),
                            PaddingRight = UDim.new(0, 8),
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Vertical,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            ClipsDescendants = true,
                            Padding = UDim.new(0, -2),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                Header = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),

                                    [Children] = {
                                        Category = scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                return `{use(questStates.CategoryStates.DisplayName)} Quest`
                                            end),
                                            TextSize = 18,
                                            TextGradient = gradient,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        }),
                                        TimeLeft = scope:Computed(function(use, scope: typeof(scope))
                                            if use(hasResetTime) then
                                                local osTime = scope:ServerTime()

                                                return scope:BuilderIconLabel({
                                                    BuilderIcon = "clock",
                                                    Text = scope:Computed(function(use)
                                                        local resetTime = use(resetTime) or 1
                                                        local osTime = use(osTime)
                                                        local timeLeft = resetTime - osTime % resetTime
                                                        local formattedTime = Utils.formatTime(timeLeft, 2, "Short")
                                                        return formattedTime
                                                    end),
                                                    LayoutOrder = 10
                                                })
                                            end
                                        end)
                                    }
                                }),
                                Padding = scope:Computed(function(use, scope: typeof(scope))
                                    if use(hasResetTime) then
                                        return scope:New "Frame" {
                                            Size = UDim2.fromOffset(0, 6),
                                            LayoutOrder = 5
                                        }
                                    end
                                end),
                                DisplayName = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 4),
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            TextTruncate = if props.DisplayNameWidth
                                                then Enum.TextTruncate.AtEnd
                                                else Enum.TextTruncate.None,
                                            [Children] = if props.DisplayNameWidth
                                                then scope:New "UISizeConstraint" {
                                                    MaxSize = scope:Computed(function(use)
                                                        return Vector2.new(use(props.DisplayNameWidth), math.huge)
                                                    end)
                                                }
                                                else nil,
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                local questCategory = use(questStates.Category)
                                                local name = use(questStates.DisplayName)
                                                local category = Constants.CategoryDisplayNames[questCategory]
                                                local text = if name then name else `{category} Quest`

                                                if use(questStates.Claimed) then
                                                    text = Utils.strikethrough(text)
                                                end
                                                return text
                                            end),
                                            TextSize = 28,
                                            TextGradient = Colors.Gradients.Yen,
                                            TextXAlignment = Enum.TextXAlignment.Left
                                        }),
                                        Completed = scope:Computed(function(use, scope: typeof(scope))
                                            if use(questStates.Completed) then
                                                return scope:Icon_26px({
                                                    Icon = Images.Icons_26px.Check,
                                                    LayoutOrder = 10,

                                                    [Children] = scope:New "UIGradient" {
                                                        Color = Colors.Gradients.Green,
                                                        Rotation = 90
                                                    }
                                                })
                                            end
                                        end)
                                    }
                                }),
                                scope:New "Frame" {
                                    Size = UDim2.fromOffset(0, 6),
                                    LayoutOrder = 15
                                },
                                scope:SplitTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        if use(questStates.Completed) then
                                            if use(questStates.Claimed) or use(props.ClaimDisabled) then
                                                return "Quest Completed!"
                                            end
                                            if not use(questStates.Locked) then
                                                return "Rewards available to claim!"
                                            end
                                        end
                                        return use(description)
                                    end),
                                    TextSize = 18,
                                    TextTransparency = scope:Switch(isClaimable)({
                                        Default = scope:Lerp(0.5, 0.25, buttonStates.HoverSelectionSpring),
                                        [true] = scope:Lerp(0.25, 0, buttonStates.HoverSelectionSpring)
                                    }),
                                    TextColor3 = scope:Switch(isClaimable)({
                                        Default = Colors.White,
                                        [true] = Colors.Green
                                    }),
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    Processors = TextProcessors.Quest,
                                    Interactable = false,
                                    Wraps = false,
                                    LayoutOrder = 20,

                                    [Children] = scope:New "UISizeConstraint" {
                                        MaxSize = Vector2.new(math.huge, 32)
                                    }
                                })
                            }
                        })
                    },
                    Styling = {
                        scope:PinButton({
                            Position = UDim2.new(1, -8, 0, 8),
                            AnchorPoint = Vector2.xAxis,
                            QuestStates = questStates,
                            OnPin = props.OnPin,
                            ZIndex = 100
                        }),
                        scope:RoundFrame({
                            Size = scope:Lerp(
                                UDim2.new(0, 8, 1, 0),
                                UDim2.new(0, 32, 1, 0),
                                buttonStates.SelectionSpring
                            ),
                            BackgroundTransparency = scope:Lerp(0.5, 0, buttonStates.SelectionSpring),
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0, 0.5),

                            DirectChildren = {
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Quests,
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageTransparency = scope:Switch(props.Selected)({
                                        Default = 1,
                                        [true] = 0
                                    })
                                })
                            },

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 90
                                }
                            }
                        }),
                        Fill = backgroundEffect:set(scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            ZIndex = -100,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = Parameters.CornerRadius
                                }
                            }
                        }),
                        scope:QuestDecal({
                            Size = UDim2.fromScale(0.35, 1),
                            Position = UDim2.fromScale(1, 0),
                            AnchorPoint = Vector2.xAxis,
                            ImageTransparency = scope:Switch(props.Selected)({
                                Default = 0.75,
                                [true] = 0.25
                            }),
                            ImageGradient = gradient,
                            ImageColor3 = scope:Switch(props.Selected)({
                                Default = Colors.White,
                                [true] = Colors.Black
                            }),
                            GradientTransparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.5, 0),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            ZIndex = -50,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = Parameters.CornerRadius
                                }
                            }
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            Transparency = scope:Switch(props.Selected)({
                                Default = 0.75,
                                [true] = 0.25
                            }),
                            Color = Colors.White,
                            CornerRadius = Parameters.CornerRadius,
                            ZIndex = 10,

                            [Children] = scope:New "UIGradient" {
                                Color = darkGradient
                            }
                        }),
                        scope:Stroke({
                            Thickness = 4,
                            Color = Colors.Black,
                            CornerRadius = Parameters.CornerRadius,
                            ZIndex = 5
                        }),
                        scope:HoverStroke({
                            Inset = -4,
                            Hovering = buttonStates.Hovering,
                            CornerRadius = Parameters.CornerRadius,
                            ZIndex = 10
                        }),
                        LeftShine = scope:New "Frame" {
                            Size = UDim2.new(1, 0, 0, 80),
                            Position = UDim2.fromScale(0, 1),
                            AnchorPoint = Vector2.new(0, 1),
                            BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                            ZIndex = -50,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.5, 1),
                                        NumberSequenceKeypoint.new(0.501, 0.8),
                                        NumberSequenceKeypoint.new(1, 1)
                                    }),
                                    Rotation = 95
                                }
                            }
                        },
                        Claimable = scope:Computed(function(use, scope: typeof(scope))
                            if use(isClaimable) then
                                return {
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = -3,
                                        Color = Colors.White,
                                        CornerRadius = Parameters.CornerRadius,
                                        ZIndex = 15,

                                        [Children] = scope:GradientShine({
                                            Color = scope:Output(Utils.overlay, Colors.Gradients.Green),
                                            Interval = 0.75,
                                            Speed = 0.5
                                        })
                                    })
                                }
                            end
                        end),
                        Selected = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Selected) then
                                local intro = scope:Intro(12)

                                return {
                                    scope:Checkered({
                                        Size = UDim2.fromScale(1, 1),
                                        ImageColor3 = Colors.Black,
                                        ImageTransparency = scope:Lerp(1, 0.75, intro),
                                        ZIndex = -40,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Parameters.CornerRadius
                                            }
                                        }
                                    }),
                                    Gradient = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                                        ZIndex = -60,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = darkGradient,
                                                Transparency = NumberSequence.new(1, 0)
                                            },
                                            scope:New "UICorner" {
                                                CornerRadius = Parameters.CornerRadius
                                            }
                                        }
                                    }
                                }
                            end
                        end)
                    }
                })
            })
        }
    }))
end
