local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    Image = require(Package.Components.Base.Image),
    Frame = require(Package.Components.Base.Frame),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    QuestDecal = require(Package.Components.Decals.QuestDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    ButtonBase = require(Package.Components.Base.Button),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    PinButton = require(Package.Components.Menu.Quests.PinButton),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Burst = require(Package.Components.Effects.Burst),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    QuestInfoProcessor = require(Package.Components.Processors.QuestInfo),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Selected: Fusion.UsedAs<boolean>,
    Index: Fusion.UsedAs<number>?,
    RerollCost: Fusion.UsedAs<number>?,
    [any]: any
}

local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(280, 320),
    AnchorPoint = Vector2.zero,

    BackgroundColor3 = Color3.fromRGB(220, 230, 227),
    HighlightColor3 = Color3.fromRGB(255, 118, 20),
    CornerRadius = UDim.new(0, 6),
    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local questStates = props.QuestStates
    local _osTime = scope:ServerTime()
    local hasRewards = scope:IsFilled(questStates.Rewards)
    local description = scope:Switch(questStates.Claimed)({
        Default = questStates.Description,
        [true] = "Quest Claimed!"
    })

    -- Styling
    local intro = scope:Intro(8)
    local isXMirrored = math.random() > 0.5
    local isYMirrored = math.random() > 0.5
    local _imageScale = scope:Lerp(0.6, 0.5, intro)

    local _effectTime = scope:Value()
    local _effectParent = scope:Value()

    -- Functions

    return scope:Frame(Utils.merge(props, {
        Rotation = 0,
        Interactable = scope:Not(questStates.Locked),

        [Children] = {
            props[Children],

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                Content = {
                    Header = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,

                        Content = {
                            DisplayName = scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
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
                                        TextSize = 24,
                                        TextWrapped = true,
                                        TextColor3 = Colors.White,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = props.FontFace,
                                        StrokeThickness = 0
                                    })
                                },
                                Styling = scope:RoundFrame({
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = props.HighlightColor3,
                                    CornerRadius = props.CornerRadius,
                                    CornerPosition = Vector2.zero
                                })
                            })
                        },
                        Styling = scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.95,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 0)
                        })
                    }),
                    Objectives = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        Content = scope:StyledScrollingFrame({
                            Size = UDim2.fromScale(1, 1),
                            ScrollBarImageColor3 = Colors.Black,
                            LayoutOrder = 10,

                            Content = {
                                Objectives = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Rotation = props.Rotation,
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
                                                    Gradient = questStates.Gradient,
                                                    BackgroundTransparency = 1,
                                                    StrokeTransparency = 1,
                                                    TextSize = 24,
                                                    TextColor3 = Colors.Black,
                                                    FontFace = props.FontFace
                                                })
                                        end)
                                    }
                                }),
                                Rewards = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(hasRewards) then
                                        return
                                    end

                                    return scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 1000,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 12),
                                                PaddingBottom = UDim.new(0, 12),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:ForPairs(
                                                scope:StableKeys(questStates.Rewards),
                                                function(use, scope: typeof(scope), index: number)
                                                    local rewardEntry = scope:KeyOf(questStates.Rewards, index)

                                                    return index,
                                                        scope:RewardSlot({
                                                            Size = UDim2.fromOffset(56, 56),
                                                            RewardEntry = rewardEntry,
                                                            Claimed = questStates.Claimed,
                                                            DisplayType = "Textless",
                                                            LayoutOrder = index,

                                                            [Children] = scope:New "UIScale" {
                                                                Scale = 36 / 48
                                                            }
                                                        })
                                                end
                                            )
                                        },
                                        Styling = scope:Frame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 0.95
                                        })
                                    })
                                end)
                            }
                        }),
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 100,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            Pin = scope:DragonSecondaryButton({
                                Size = UDim2.fromOffset(48, 48),
                                Icon = Images.Icons_26px.Pin,
                                ImageColor3 = scope:Switch(questStates.Pinned)({
                                    Default = Colors.LightGray,
                                    [true] = Colors.DragonOrange
                                }),
                                Disabled = questStates.Claimed,

                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [Keys.Tooltip] = scope:Switch(questStates.Pinned)({
                                    Default = "Pin Quest",
                                    [true] = "Unpin Quest"
                                }),

                                [OnEvent("Activated")] = function()
                                    Actions.PinQuest(peek(questStates.Category), peek(questStates.Quest))
                                end
                            }),
                            Action = scope:DragonSecondaryButton({
                                Size = UDim2.new(1, 0, 0, 48),
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    if use(questStates.Claimable) then
                                        return "Get Rewards"
                                    end
                                    if use(questStates.Claimed) then
                                        return "Claimed"
                                    end
                                    if use(questStates.HasGuideAction) then
                                        return "Go Now"
                                    end
                                    return "In Progress"
                                end),
                                Tag = scope:Computed(function(use, scope: typeof(scope))
                                    if use(questStates.Claimable) then
                                        return "!"
                                    end
                                end),
                                Disabled = scope:Computed(function(use)
                                    if use(questStates.Claimable) then
                                        return false
                                    end
                                    if use(questStates.Claimed) then
                                        return true
                                    end
                                    if use(questStates.HasGuideAction) then
                                        return false
                                    end
                                    return true
                                end),
                                ImageColor3 = scope:Switch(questStates.Claimable)({
                                    Default = Colors.DragonSecondaryOrange,
                                    [false] = Colors.Blue
                                }),
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = function()
                                    if peek(questStates.Claimable) then
                                        Actions.ClaimQuest(peek(questStates.Category), peek(questStates.Quest))
                                    elseif peek(questStates.HasGuideAction) then
                                        local guideAction = peek(questStates.GuideAction)
                                        local guideArguments = peek(questStates.GuideArguments) or {}
                                        return Actions[guideAction](table.unpack(guideArguments))
                                    end
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    })
                },
                Styling = scope:Frame({
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = props.BackgroundColor3,
                    BackgroundTransparency = 0,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:New "UIShadow" {
                            BlurRadius = UDim.new(0, 8),
                            Offset = UDim2.fromOffset(0, 4),
                            Color = Colors.Black,
                            Transparency = 0.5
                        },
                        Gradient = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.75,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                },
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            Color = props.BackgroundColor3,
                            CornerRadius = props.CornerRadius,
                            ZIndex = 5
                        }),
                        scope:Stroke({
                            Inset = -2,
                            Thickness = 2,
                            CornerRadius = props.CornerRadius,
                            ZIndex = 5
                        })
                    }
                }),
                Overlay = {
                    Claimed = scope:Computed(function(use, scope: typeof(scope))
                        if not use(questStates.Claimed) then
                            return
                        end

                        return scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.65,

                            [Children] = scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        })
                    end),
                    Right = scope:Image({
                        Size = UDim2.new(1, 0, 0, 8),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Rotation = 90,
                        AnchorPoint = Vector2.new(0, 0.5),
                        Image = "rbxassetid://92202752592561",
                        ImageColor3 = Colors.Black,
                        ImageWidth = 800,
                        ImageHeight = 8,
                        ScaleType = Enum.ScaleType.Crop,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.2, 0),
                                NumberSequenceKeypoint.new(0.8, 0),
                                NumberSequenceKeypoint.new(1, 1)
                            })
                        }
                    }),
                    Left = scope:Image({
                        Size = UDim2.new(1, 0, 0, 8),
                        Position = UDim2.fromScale(-0.5, 0.5),
                        Rotation = 90,
                        AnchorPoint = Vector2.new(0, 0.5),
                        Image = "rbxassetid://92202752592561",
                        ImageColor3 = Colors.Black,
                        ImageWidth = 800,
                        ImageHeight = 8,
                        MirrorXAxis = true,
                        MirrorYAxis = true,
                        ScaleType = Enum.ScaleType.Crop,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.2, 0),
                                NumberSequenceKeypoint.new(0.8, 0),
                                NumberSequenceKeypoint.new(1, 1)
                            })
                        }
                    })
                }
            })
        }
    }))
end
