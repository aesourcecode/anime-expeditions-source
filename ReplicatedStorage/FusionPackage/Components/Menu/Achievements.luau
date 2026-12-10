local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    NotificationIcon = require(Package.Components.Icons.Notification),
    QuestList = require(Package.Components.Menu.Quests.QuestList),
    QuestView = require(Package.Components.Menu.Quests.QuestView),
    QuestButton = require(Package.Components.Menu.Quests.StandaloneButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    QuestNotificationHandler = require(Package.Components.Base.Button.MenuButton.Notifications.Quests.Quests)
}

type Properties = {
    SelectedQuest: Fusion.UsedAs<string>?,
    SelectedCategory: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local categories = scope:Computed(function(use, scope: typeof(scope))
        local Quests = use(Dependencies.Quests) or {}
        local categories = Quests.Categories or {}
        local output = {}

        for category, categoryInfo in categories do
            if categoryInfo.IsAchievement then
                table.insert(output, category)
            end
        end
        table.sort(output)
        return output
    end)

    local selectedCategory = scope:Value(peek(categories)[1])
    local categoryStates = scope:QuestCategoryProcessor({
        Category = selectedCategory
    })
    local hasRewards = scope:IsFilled(categoryStates.Rewards)

    -- Styling
    local _intro = scope:Intro(12)
    local hasQuestNotification = scope:QuestNotificationHandler()

    return scope:Menu({
        Size = Constants.Size.Menu,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Achievements",
        Gradient = categoryStates.Gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        HeaderChildren = {
            scope:DarkGrayButton({
                Size = UDim2.fromOffset(240, 48),
                Position = UDim2.fromScale(1, 0.5),
                AnchorPoint = Vector2.new(1, 0.5),
                Gradient = Colors.Gradients.Quests,
                Text = "Quests",
                TextSize = 22,
                FontFace = Font.fromName("FredokaOne"),

                [OnEvent("Activated")] = function()
                    Actions.ToggleMenu("Quests")
                end,

                [Children] = {
                    Notification = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasQuestNotification) then
                            return scope:NotificationIcon({})
                        end
                    end)
                }
            })
        },

        OnClose = function()
            Actions.ToggleMenu("Achievements")
        end,

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Categories = scope:StyledBlock({
                Size = UDim2.new(0, 280, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    ClaimAll = scope:Sizeless({
                        [Children] = scope:PrimaryButton({
                            Size = UDim2.new(1, 0, 0, 56),
                            Position = UDim2.fromScale(0, 1),
                            AnchorPoint = Vector2.yAxis,
                            Text = "Claim All",
                            TextSize = 24,
                            Gradient = Colors.Gradients.Green,
                            Disabled = scope:Not(categoryStates.HasClaimableQuests),

                            [OnEvent("Activated")] = function()
                                local category = peek(categoryStates.Category)
                                Actions.ClaimQuestCategory(category)
                            end
                        })
                    }),
                    scope:ForPairs(categories, function(use, scope: typeof(scope), index: number, category: string)
                        local categoryStates = scope:QuestCategoryProcessor({
                            Category = category
                        })
                        local hasCategoryReward = scope:And(
                            scope:IsFilled(categoryStates.Rewards),
                            categoryStates.Completed,
                            scope:Not(categoryStates.Claimed)
                        )

                        local gradient = scope:Switch(category)({
                            Default = categoryStates.Gradient,
                            All = Colors.Gradients.Yen
                        })
                        local selectedGradient = scope:Switch(selectedCategory)({
                            Default = Colors.Gradients.DarkGrey,
                            [category] = gradient
                        })

                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 56),
                                Text = categoryStates.DisplayName,
                                TextSize = 24,
                                Gradient = selectedGradient,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    selectedCategory:set(category)
                                end,

                                [Children] = {
                                    Claimable = scope:Computed(function(use, scope: typeof(scope))
                                        if use(categoryStates.HasClaimableQuests) or use(hasCategoryReward) then
                                            return scope:NotificationIcon({})
                                        end
                                    end)
                                }
                            })
                    end)
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.yAxis,

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0, 1),
                        Rotation = 90
                    }
                })
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        -- StrokeTransparency = 0, BackgroundTransparency = 1, Gradient =
                        -- categoryStates.Gradient,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            Progress = scope:MultiLabeledBar({
                                Size = UDim2.new(1, 0, 0, 12),
                                Gradient = categoryStates.Gradient,
                                Progress = scope:Computed(function(use, scope: typeof(scope))
                                    local questCount = use(categoryStates.QuestCount) or 1
                                    local completedCount = use(categoryStates.CompletedCount) or 0
                                    return math.clamp(completedCount / questCount, 0, 1)
                                end),
                                LayoutOrder = 10,

                                Labels = {
                                    [1] = {
                                        Text = "Category Progress",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    },
                                    [2] = {
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local questCount = use(categoryStates.QuestCount) or 1
                                            local completedCount = use(categoryStates.CompletedCount) or 0
                                            local percentage = Utils.roundNumber(completedCount / questCount * 100)
                                            return `{completedCount} / {questCount} ({percentage}%)`
                                        end),
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }
                                }
                            }),
                            Rewards = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasRewards) then
                                    return {
                                        scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 12),
                                            LayoutOrder = 20,

                                            [Children] = {
                                                scope:New "UIPadding" {
                                                    PaddingBottom = UDim.new(0, 4)
                                                },
                                                scope:DarkGrayVirtualScroller({
                                                    BackgroundColor3 = Colors.Black,
                                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                                    Rewards = categoryStates.Rewards,
                                                    SlotSize = 80,
                                                    ItemHeight = 72,
                                                    -- Gradient = categoryStates.Gradient,
                                                    ScrollingFrameConstructor = Components.RewardScroller,

                                                    [Children] = scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    }
                                                }),
                                                scope:PrimaryButton({
                                                    Size = UDim2.fromOffset(56, 0),
                                                    Icon = scope:Switch(categoryStates.Claimed)({
                                                        Default = Images.Icons_26px.Gift,
                                                        [true] = Images.Icons_26px.Check
                                                    }),
                                                    Gradient = Colors.Gradients.Green,
                                                    Disabled = scope:Or(
                                                        categoryStates.Claimed,
                                                        scope:Not(categoryStates.Completed)
                                                    ),
                                                    LayoutOrder = 20,

                                                    [OnEvent("Activated")] = function()
                                                        Actions.ClaimAchievementCategory(peek(selectedCategory))
                                                    end,

                                                    [Children] = scope:New "UIFlexItem" {
                                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                                    }
                                                })
                                            }
                                        })
                                    }
                                end
                            end)
                        }
                    }),
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Achievements",
                        TextSize = 20,
                        TextGradient = categoryStates.Gradient,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 40
                    }),
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 0),
                        BackgroundTransparency = 1,
                        ItemCount = categoryStates.QuestCount,
                        ItemHeight = 120,
                        ItemPadding = 12,
                        LayoutOrder = 50,

                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),

                        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                            local info = scope:KeyOf(categoryStates.QuestArray, index)
                            local questStates = scope:QuestDataProcessor({
                                Quest = scope:KeyOf(info, "Quest"),
                                Category = scope:KeyOf(info, "Category")
                            })

                            return scope:QuestButton({
                                QuestStates = questStates,
                                OnClaim = function()
                                    Actions.ClaimQuest(peek(questStates.Category), peek(questStates.Quest))
                                end,
                                OnPin = function()
                                    Actions.PinQuest(peek(questStates.Category), peek(questStates.Quest))
                                end
                            })
                        end,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            })
        }
    })
end
