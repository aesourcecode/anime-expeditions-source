local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    BuilderIconLabel = require(Package.Components.Labels.StyledIconLabel.Builder),
    QuestDecal = require(Package.Components.Decals.QuestDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel),
    QuestClaimButton = require(Package.Components.Menu.Quests.ClaimButton),
    UnitTrialButton = require(Package.Components.Menu.Quests.UnitTrialButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = {
    Selection: Fusion.Value<{}>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    UIScale: Fusion.UsedAs<number>?,
    CategoryStates: QuestCategoryProcessor.State,
    QuestStates: any?,
    TrialUnit: Fusion.UsedAs<string>?,
    TrialButtonText: Fusion.UsedAs<string>?,
    TrialEnabled: Fusion.UsedAs<boolean>?,
    OnTrialActivated: (() -> ())?,
    CategoryLabel: Fusion.UsedAs<string>?,
    DetailContent: any?,
    ClaimDisabled: Fusion.UsedAs<boolean>?,
    OnClaim: ((category: string, questId: string) -> ())?,
    OnPin: ((category: string, questId: string) -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local categoryStates = props.CategoryStates

    -- States
    local selectedInfo = props.Selection or scope:Value({})
    local selectedCategory = scope:KeyOf(selectedInfo, "Category")
    local selectedName = scope:KeyOf(selectedInfo, "Quest")

    local questStates = props.QuestStates
        or scope:QuestDataProcessor({
            Quest = selectedName,
            Category = selectedCategory
        })
    local resetTime = scope:KeyOf(questStates.CategoryStates.CategoryInfo, "ResetTime")
    local hasResetTime = scope:IsValid(resetTime)

    -- Unit Trial
    local trialInfo = scope:Computed(function(use, scope: typeof(scope))
        local trialUnit = use(props.TrialUnit)
        if trialUnit then
            return { Value = trialUnit }
        end
        local objectives = use(questStates.Objectives) or {}

        for _, objectiveInfo in objectives do
            if objectiveInfo.Type ~= "FinishMap" then
                continue
            end

            local conditions = objectiveInfo.Conditions or {}
            for _, conditionInfo in conditions do
                if conditionInfo.ValueName == "TrialUnit" then
                    return conditionInfo
                end
            end
        end
    end)
    local hasTrial = scope:IsValid(trialInfo)
    local isTrialButtonVisible = scope:And(hasTrial, scope:Not(questStates.Completed))

    -- Styling
    local intro = scope:Intro(12)
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = scope:Fallback(props.Gradient, questStates.Gradient)
    local darkGradient = scope:Output(Utils.overlay, gradient, Colors.Black, 0.5)

    scope:Observer(selectedName):onChange(function()
        intro:setPosition(0)
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(questStates.HasQuest) then
            return component:set(scope:Block({
                Size = props.Size or UDim2.fromScale(0.4, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = props.LayoutOrder,
                ZIndex = props.ZIndex,

                [Children] = {
                    props[Children],

                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:Lerp(UDim.new(0, 32), UDim.new(), intro)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, -2),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 4),
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16)
                                    },
                                    scope:FlowLabel({
                                        Size = UDim2.fromScale(1.5, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local category = use(questStates.CategoryStates.DisplayName) or "Player"
                                            return use(props.CategoryLabel) or `{category} Quest`
                                        end),
                                        TextSize = 20,
                                        TextGradient = gradient,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = questStates.DisplayName,
                                        TextSize = 32,
                                        TextGradient = Colors.Gradients.Yen,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        TextWrapped = true,
                                        LayoutOrder = 10
                                    }),
                                    TimeLeft = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasResetTime) then
                                            local osTime = scope:ServerTime()

                                            return {
                                                scope:New "Frame" {
                                                    Size = UDim2.fromOffset(0, 12),
                                                    LayoutOrder = 15
                                                },
                                                scope:BuilderIconLabel({
                                                    BuilderIcon = "clock",
                                                    Text = scope:Computed(function(use)
                                                        local resetTime = use(resetTime) or 1
                                                        local osTime = use(osTime)
                                                        local timeLeft = resetTime - osTime % resetTime
                                                        local formattedTime = Utils.formatTime(timeLeft, 2, "Short")
                                                        return formattedTime
                                                    end),
                                                    LayoutOrder = 20
                                                })
                                            }
                                        end
                                    end)
                                }
                            }),

                            Content = scope:New "ScrollingFrame" {
                                Size = UDim2.fromScale(1, 0),
                                CanvasSize = UDim2.fromScale(1, 0),
                                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                                ScrollingDirection = Enum.ScrollingDirection.Y,
                                ScrollBarThickness = 8,
                                ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                                BackgroundTransparency = 1,
                                LayoutOrder = 20,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 24)
                                    },
                                    scope:New "UIListLayout" {
                                        SortOrder = Enum.SortOrder.LayoutOrder,
                                        Padding = UDim.new(0, 24)
                                    },
                                    props.DetailContent,
                                    Description = scope:Computed(function(use, scope: typeof(scope))
                                        if use(questStates.HasDescription) then
                                            return scope:SplitTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = questStates.Description,
                                                TextSize = 18,
                                                TextTransparency = 0.2,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextYAlignment = Enum.TextYAlignment.Top,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                Processors = TextProcessors.Quest,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 8)
                                                    }
                                                }
                                            })
                                        end
                                    end),
                                    Objectives = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:ForPairs(questStates.Objectives, function(
                                                use,
                                                scope: typeof(scope),
                                                objectiveName: string,
                                                objectiveInfo
                                            )
                                                return objectiveName,
                                                    scope:ObjectiveLabel({
                                                        Objective = objectiveName,
                                                        QuestStates = questStates,
                                                        Gradient = gradient
                                                    })
                                            end)
                                        }
                                    })
                                }
                            },

                            Rewards = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 40,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 16)
                                    },
                                    scope:BlackVirtualScroller({
                                        Rewards = questStates.Rewards,
                                        UIScale = props.UIScale,
                                        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                                        ItemHeight = 80,
                                        SlotSize = 96,
                                        Textless = true,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RewardScroller
                                    })
                                }
                            })
                        },
                        Styling = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.75,
                                ClipsDescendants = true,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = darkGradient,
                                        Transparency = NumberSequence.new(1, 0),
                                        Rotation = -90
                                    },
                                    scope:Shine({
                                        Size = UDim2.fromScale(4, 4),
                                        Position = scope:Lerp(
                                            UDim2.fromScale(1, 0),
                                            scope:Computed(function(use, scope: typeof(scope))
                                                local inputPosition = use(inputPosition) or Vector2.zero
                                                return UDim2.fromScale(
                                                    1 + inputPosition.X * 0.2,
                                                    0 + inputPosition.Y * 0.2
                                                )
                                            end),
                                            intro
                                        ),
                                        AnchorPoint = Vector2.new(0.4, 0.6),
                                        Transparency = 0.25,
                                        Gradient = scope:Output(Utils.overlay, gradient),

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    }),
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 0.6),
                                        Position = UDim2.fromScale(0, 1),
                                        AnchorPoint = Vector2.yAxis,
                                        BackgroundTransparency = 1,

                                        [Children] = {
                                            scope:QuestDecal({
                                                Size = UDim2.fromScale(1.05, 1.05),
                                                Position = scope:Lerp(
                                                    UDim2.fromScale(0.5, 0.5),
                                                    scope:Computed(function(use, scope: typeof(scope))
                                                        local inputPosition = use(inputPosition) or Vector2.zero
                                                        return UDim2.fromScale(
                                                            0.5 + inputPosition.X * 0.05,
                                                            0.5 + inputPosition.Y * 0.05
                                                        )
                                                    end),
                                                    intro
                                                ),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                ImageTransparency = 0.85,
                                                ImageGradient = gradient,
                                                GradientTransparency = NumberSequence.new(1, 0),
                                                GradientRotation = 90,
                                                ImageOffset = Vector2.new(0, -0.6),
                                                RandomMirroring = Vector2.zero,
                                                ZIndex = 10,

                                                [Children] = scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                }
                                            })
                                        }
                                    }
                                }
                            },
                            scope:Checkered({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0.75,
                                ZIndex = 20
                            })
                        },
                        Overlay = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = intro
                            }
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 50,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            TrialButton = scope:Computed(function(use, scope: typeof(scope))
                                if use(isTrialButtonVisible) then
                                    return scope:UnitTrialButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Text = props.TrialButtonText or "Enter Unit Trial",
                                        Enabled = props.TrialEnabled,
                                        OnActivated = props.OnTrialActivated,
                                        TrialUnit = scope:KeyOf(trialInfo, "Value"),
                                        Gradient = gradient,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                end
                            end),
                            ClaimButton = scope:Computed(function(use, scope: typeof(scope))
                                if not use(isTrialButtonVisible) and not use(props.ClaimDisabled) then
                                    return scope:QuestClaimButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        QuestStates = questStates,

                                        [OnEvent("Activated")] = function()
                                            (props.OnClaim or Actions.ClaimQuest)(
                                                peek(selectedCategory),
                                                peek(selectedName)
                                            )
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                end
                            end),
                            PinButton = scope:Computed(function(use, scope: typeof(scope))
                                if not use(questStates.Claimed) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(56, 56),
                                        Icon = Images.Icons_26px.Pin,
                                        Gradient = scope:Computed(function(use, scope: typeof(scope))
                                            if use(questStates.Pinned) then
                                                return Colors.Gradients.Green
                                            end
                                            return ColorSequence.new(Colors.Gray)
                                        end),
                                        Enabled = true,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = function()
                                            (props.OnPin or Actions.PinQuest)(
                                                peek(selectedCategory),
                                                peek(selectedName)
                                            )
                                        end
                                    })
                                end
                            end)
                        }
                    })
                }
            }))
        end
    end)
end
