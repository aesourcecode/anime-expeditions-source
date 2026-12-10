local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    QuestButton = require(Package.Components.Menu.Quests.StandaloneButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    EventRewards = require(Package.Components.Menu.EventView.Shared.EventRewards),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    BountyQuest = require(script.BountyQuest)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

const QUEST_DISPLAY_INFO = {
    [1] = {
        Height = 0.1,
        Rotation = 5
    },
    [2] = {
        Height = 0.6,
        Rotation = -10
    },
    [3] = {
        Height = 0.15,
        Rotation = -5
    },
    [4] = {
        Height = 0.9,
        Rotation = 10
    },
    [5] = {
        Height = 0.3,
        Rotation = -10
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local questCategory = scope:KeyOf(eventStates.QuestCategories, 1)
    local categoryStates = scope:QuestCategoryProcessor({
        Category = questCategory,
        Unsorted = true
    })
    local questOrder = scope:KeyOf(categoryStates.Data, "QuestOrder")
    local questArray = scope:Computed(function(use)
        local quests = use(categoryStates.QuestArray) or {}
        local questOrder = use(questOrder) or {}

        table.sort(quests, function(a, b)
            local questIdA, questIdB = a.Quest, b.Quest
            local orderA = table.find(questOrder, questIdA) or 100
            local orderB = table.find(questOrder, questIdB) or 100

            if orderA ~= orderB then
                return orderA < orderB
            end
            local layoutOrderA = a.Info.LayoutOrder or 1
            local layoutOrderB = b.Info.LayoutOrder or 1
            if layoutOrderA ~= layoutOrderB then
                return layoutOrderA < layoutOrderB
            end
            return questIdA < questIdB
        end)
        return quests
    end)
    local rerollCost = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.GetBountyRerollCost then
            return eventInfo:GetBountyRerollCost()
        end
        return 0
    end)

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return {
        scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 16),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16)
                },
                scope:StyledVirtualScroller({
                    Size = UDim2.fromScale(1, 1),
                    ScrollBarImageColor3 = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                    ScrollingDirection = Enum.ScrollingDirection.X,
                    PaddingTop = UDim.new(0, 32),
                    PaddingBottom = UDim.new(0, 32),
                    PaddingLeft = UDim.new(0, 64),
                    PaddingRight = UDim.new(0, 64),

                    ItemCount = scope:Fallback(
                        scope:KeyOf(categoryStates.CategoryInfo, "MaxQuests"),
                        #QUEST_DISPLAY_INFO
                    ),
                    ItemHeight = 200,
                    ItemPadding = 96,
                    RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                        local scope = innerScope(scope, Fusion, State, Components)

                        local displayInfo = scope:KeyOf(QUEST_DISPLAY_INFO, index)
                        local questStates = scope:QuestDataProcessor({
                            Category = categoryStates.Category,
                            Quest = scope:KeyOf(questArray, index, "Quest")
                        })

                        return scope:Frame({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.X,

                            [Children] = {
                                scope:BountyQuest({
                                    Position = scope:Computed(function(use)
                                        local displayInfo = use(displayInfo) or {}
                                        return UDim2.fromScale(0, displayInfo.Height or 0)
                                    end),
                                    AnchorPoint = scope:Computed(function(use)
                                        local displayInfo = use(displayInfo) or {}
                                        return Vector2.new(0, displayInfo.Height or 0)
                                    end),
                                    QuestStates = questStates,
                                    RerollCost = rerollCost,
                                    Index = index,
                                    ZIndex = displayInfo.ZIndex
                                })
                            }
                        })
                    end,

                    Overlay = {
                        scope:Stroke({
                            Thickness = 4,
                            Inset = 4,
                            Transparency = 0.5,
                            CornerRadius = Constants.CornerRadius.Block
                        })
                    }
                })
            },
            Styling = {
                scope:Output(eventStates.StyledFrame, scope),

                scope:Frame({
                    Size = UDim2.new(1, -32, 1, -32),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = 0.5,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = Constants.CornerRadius.Block
                        }
                    }
                })
            },

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UISizeConstraint" {
                    MaxSize = Vector2.new(math.huge, 640)
                }
            }
        })
    }
end
