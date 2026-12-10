local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    ButtonBase = require(Package.Components.Base.Button),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    QuestDecal = require(Package.Components.Decals.QuestDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QuestInfoProcessor = require(Package.Components.Processors.QuestInfo),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Selected: Fusion.UsedAs<boolean>,
    Navigation: Fusion.UsedAs<boolean>?,

    RerollCost: Fusion.UsedAs<Types.RewardEntry>?,
    OnReroll: (() -> ())?,
    ClaimDisabled: Fusion.UsedAs<boolean>?,
    OnClaim: ((category: string, quest: string) -> ())?,
    OnPin: ((category: string, quest: string) -> ())?,
    OnGuide: ((action: string, arguments: { any }) -> ())?,
    [any]: any
}

local Parameters = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local questStates = props.QuestStates
    local claimDisabled =
        scope:Or(scope:Fallback(props.ClaimDisabled, false), questStates.Claimed, scope:Not(questStates.Completed))
    local hasRewards = scope:IsFilled(questStates.Rewards)
    local description = scope:Switch(questStates.Claimed)({
        Default = questStates.Description,
        [true] = "Quest Claimed!"
    })

    -- Styling
    local backgroundEffect = scope:Value()

    local gradient = scope:Switch(questStates.Claimed)({
        Default = scope:Fallback(props.Gradient, questStates.Gradient),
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

    -- Navigation
    local guideButton = scope:Value()
    local claimButton = scope:Value()

    return scope:New "Frame" {
        Size = UDim2.new(1, 0, 0, 120),
        AnchorPoint = Vector2.zero,
        LayoutOrder = props.LayoutOrder,
        Interactable = scope:Not(questStates.Locked),
        ZIndex = props.ZIndex,

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),

            Content = {
                GuideNavigation = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.Navigation) then
                        return
                    end
                    if use(questStates.Completed) then
                        return
                    end

                    scope:HighlightInput({
                        GuiObjects = { guideButton }
                    })
                end),
                ClaimNavigation = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.Navigation) then
                        return
                    end
                    if not use(questStates.Completed) then
                        return
                    end
                    if use(questStates.Claimed) then
                        return
                    end

                    scope:HighlightInput({
                        GuiObjects = { claimButton }
                    })
                end),

                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 24),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                },
                scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Vertical,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, -2),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Category = scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local displayName = use(questStates.CategoryStates.DisplayName)

                                if use(questStates.IsAchievement) then
                                    return `{displayName} Achievement`
                                end
                                return `{displayName} Quest`
                            end),
                            TextSize = 18,
                            TextGradient = gradient,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            -- TextWrapped = true,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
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
                        Description = scope:SplitTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = description,
                            TextSize = 18,
                            TextTransparency = scope:Switch(questStates.Claimable)({
                                Default = 0.5,
                                [true] = 0.25
                            }),
                            TextColor3 = scope:Switch(questStates.Claimable)({
                                Default = Colors.White,
                                [true] = Colors.Green
                            }),
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            Processors = TextProcessors.Quest,
                            LayoutOrder = 20,

                            [Children] = scope:New "UISizeConstraint" {
                                MaxSize = Vector2.new(math.huge, 32)
                            }
                        })
                    }
                }),
                Rewards = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasRewards) then
                        return scope:DarkGrayBlock({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            BackgroundTransparency = 0.5,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 8),
                                    PaddingRight = UDim.new(0, 8),
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8)
                                },
                                scope:ForPairs(
                                    scope:StableKeys(questStates.Rewards),
                                    function(use, scope: typeof(scope), index: number)
                                        local rewardEntry = scope:KeyOf(questStates.Rewards, index)

                                        return index,
                                            scope:RewardSlot({
                                                Size = UDim2.fromOffset(80, 80),
                                                RewardEntry = rewardEntry,
                                                LayoutOrder = index,

                                                [Children] = scope:New "UIScale" {
                                                    Scale = 64 / 80
                                                }
                                            })
                                    end
                                )
                            }
                        })
                    end
                end),
                Actions = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.X,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 20,

                    [Children] = {
                        LeftColumn = scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.X,
                            VerticalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            [Children] = {
                                Pin = scope:PrimaryButton({
                                    Size = UDim2.new(0, 56, 1, 0),
                                    Icon = Images.Icons_26px.Pin,
                                    Gradient = scope:Switch(questStates.Pinned)({
                                        Default = Colors.Gradients.Grey,
                                        [true] = questStates.Gradient
                                    }),
                                    Disabled = questStates.Claimed,
                                    LayoutOrder = 15,

                                    [Keys.Tooltip] = scope:Switch(questStates.Pinned)({
                                        Default = "Pin Quest",
                                        [true] = "Unpin Quest"
                                    }),

                                    [OnEvent("Activated")] = function()
                                        local onPin = props.OnPin or Actions.PinQuest
                                        onPin(peek(questStates.Category), peek(questStates.Quest))
                                    end
                                }),
                                Guide = scope:Computed(function(use, scope: typeof(scope))
                                    if use(questStates.HasGuideAction) and not use(questStates.Claimed) then
                                        return guideButton:set(scope:PrimaryButton({
                                            Size = UDim2.new(0, 56, 1, 0),
                                            Icon = Images.Icons_26px.RightArrow,
                                            Gradient = Colors.Gradients.Yellow,
                                            LayoutOrder = 25,

                                            [Keys.Tooltip] = "Go to Quest",

                                            [OnEvent("Activated")] = function()
                                                local guideAction = peek(questStates.GuideAction)
                                                local guideArguments = peek(questStates.GuideArguments) or {}
                                                if props.OnGuide then
                                                    return props.OnGuide(guideAction, guideArguments)
                                                end
                                                return Actions[guideAction](table.unpack(guideArguments))
                                            end
                                        }))
                                    end
                                end)
                            }
                        }),
                        RightColumn = scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.X,
                            VerticalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 20,

                            [Children] = {
                                Claim = claimButton:set(scope:PrimaryButton({
                                    Size = UDim2.new(0, 56, 1, 0),
                                    Icon = scope:Computed(function(use, scope: typeof(scope))
                                        if use(questStates.Claimed) or use(questStates.Claimable) then
                                            return Images.Icons_26px.Check
                                        end
                                        return Images.Icons_26px.Close
                                    end),
                                    Gradient = Colors.Gradients.Green,
                                    Disabled = claimDisabled,
                                    LayoutOrder = 10,

                                    [OnEvent("Activated")] = function()
                                        if peek(claimDisabled) then
                                            return
                                        end

                                        local onClaim = props.OnClaim or Actions.ClaimQuest
                                        onClaim(peek(questStates.Category), peek(questStates.Quest))
                                    end
                                })),
                                Reroll = scope:Computed(function(use, scope: typeof(scope))
                                    local onReroll = use(props.OnReroll)
                                    if not onReroll or use(questStates.Completed) or use(questStates.Claimed) then
                                        return
                                    end

                                    local costAsset = scope:KeyOf(props.RerollCost, "Asset")
                                    local costAmount = scope:KeyOf(props.RerollCost, "Amount")

                                    local function confirmReroll(questName: string)
                                        if peek(costAmount) then
                                            local promptScope = scope.scoped(Fusion, State, Components)

                                            table.insert(
                                                scope:ConfirmationPrompt({
                                                    Title = "Reroll Confirmation",
                                                    Text = "Are you sure you would like to reroll this quest?",
                                                    SubText = promptScope:Output(
                                                        string.format,
                                                        "(Current Quest: %s)",
                                                        questStates.DisplayName
                                                    ),

                                                    Price = costAmount,
                                                    Currency = costAsset,
                                                    BuyText = "Reroll",
                                                    OnAccept = function()
                                                        onReroll(questName)
                                                    end,
                                                    OnCancel = function() end
                                                }),
                                                promptScope
                                            )
                                        else
                                            onReroll(questName)
                                        end
                                    end

                                    return guideButton:set(scope:PrimaryButton({
                                        Size = UDim2.new(0, 56, 1, 0),
                                        Icon = Images.Icons_26px.Change,
                                        Gradient = Colors.Gradients.Purple,
                                        LayoutOrder = 20,

                                        [Keys.Tooltip] = "Reroll Quest",

                                        [OnEvent("Activated")] = function()
                                            return confirmReroll(peek(questStates.Quest))
                                        end
                                    }))
                                end)
                            }
                        })
                    }
                })
            },
            Styling = {
                scope:RoundFrame({
                    Size = UDim2.new(0, 8, 1, 0),
                    BackgroundTransparency = 0.5,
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
                Claimable = scope:Computed(function(use, scope: typeof(scope))
                    if use(questStates.Claimable) then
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
            },
            Overlay = scope:Computed(function(use, scope: typeof(scope))
                if use(questStates.Locked) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.25,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Parameters.CornerRadius
                            },
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Locked
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Locked",
                                TextSize = 28,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Flatten(scope:Computed(function(use, scope: typeof(scope))
                                    local requiredQuestStates = scope:ForPairs(
                                        questStates.PrerequisiteCompletion,
                                        function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            isCompleted: Fusion.UsedAs<boolean>
                                        )
                                            if not use(isCompleted) then
                                                return index,
                                                    scope:QuestInfoProcessor({
                                                        Quest = scope:KeyOf(questStates.Prerequisites, index),
                                                        Category = questStates.Category
                                                    })
                                            end
                                        end
                                    )

                                    return scope:Computed(function(use, scope: typeof(scope))
                                        local requiredQuestStates = use(requiredQuestStates)
                                        local toConcat = {}

                                        for _, questStates in requiredQuestStates do
                                            table.insert(
                                                toConcat,
                                                Utils.transparency(use(questStates.DisplayName), 0.25)
                                            )
                                        end
                                        return `You must complete {table.concat(toConcat, ", ")} first!`
                                    end)
                                end)),
                                TextSize = 18,
                                TextTransparency = 0.5,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 20
                            })
                        }
                    })
                end
            end)
        })
    }
end
