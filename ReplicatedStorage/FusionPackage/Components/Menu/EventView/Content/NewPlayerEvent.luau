local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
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
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local selectedChapter = scope:Value(1)
    local questCategory = scope:KeyOf(eventStates.QuestCategories, 1)
    local categoryStates = scope:QuestCategoryProcessor({
        Category = questCategory,
        Unsorted = true
    })
    local chapterRewards = scope:KeyOf(categoryStates.CategoryInfo, "ChapterRewards")
    local chapterCount = scope:Length(chapterRewards)

    -- Chapter completion quests
    local currentChapter = scope:Computed(function(use, scope: typeof(scope))
        local categoryQuests = use(categoryStates.QuestArray)
        local output = {}

        for _, arrayData in categoryQuests do
            local questId = arrayData.Quest
            local questInfo = arrayData.Info or {}
            local chapterIndex = tonumber(string.sub(questId, 8))
            if not chapterIndex then
                continue
            end

            if not arrayData.Claimed then
                return chapterIndex
            end
        end
        return 1
    end)

    -- Filtered to only show selected chapter's quests
    local filteredQuestArray = scope:Computed(function(use, scope: typeof(scope))
        local categoryQuests = use(categoryStates.QuestArray)
        local selectedChapter = use(selectedChapter)
        local output = {}

        for _, arrayData in categoryQuests do
            local questInfo = arrayData.Info or {}

            if questInfo.Chapter == selectedChapter then
                table.insert(output, arrayData)
            end
        end
        return output
    end)

    -- Player's next unclaimed quest, ordered by chapter and quest index
    local currentQuest = scope:Computed(function(use, scope: typeof(scope))
        local categoryQuests = use(categoryStates.QuestArray)
        local currentChapter = use(currentChapter)

        for _, arrayData in categoryQuests do
            local questInfo = arrayData.Info or {}
            if questInfo.Chapter ~= currentChapter then
                continue
            end

            if not arrayData.Claimed then
                return arrayData.Quest
            end
        end
    end)

    -- Auto select current chapter
    selectedChapter:set(peek(currentChapter))

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return {
        scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UISizeConstraint" {
                    MaxSize = Vector2.new(880, math.huge)
                },
                scope:BlackBlock({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Gradient = eventStates.Gradient,
                    VerticalFlex = Enum.UIFlexAlignment.Fill,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 16),
                            PaddingBottom = UDim.new(0, 16),
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 16)
                        },
                        scope:ForPairs(
                            scope:Output(table.create, chapterCount, true),
                            function(use, scope: typeof(scope), index: number)
                                -- States
                                local questName = scope:Output(string.format, "Chapter%i", index)
                                local questStates = scope:QuestDataProcessor({
                                    Quest = questName,
                                    Category = questCategory
                                })
                                local isLocked = scope:IsGreaterThan(index, currentChapter)
                                local hasLabel = scope:Not(scope:Or(isLocked, questStates.Claimed))
                                local progressLabel = scope:Output(
                                    string.format,
                                    "%i / %i",
                                    scope:Fallback(questStates.PrimaryProgress, 0),
                                    questStates.PrimaryGoal
                                )

                                -- Styling
                                local isSelected = scope:IsEqual(selectedChapter, index)

                                return index,
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(64, 64),
                                        AnchorPoint = Vector2.zero,
                                        Text = index,
                                        TextSize = 24,
                                        Label = scope:Switch(hasLabel)({
                                            [true] = progressLabel
                                        }),
                                        LabelSize = 18,
                                        Gradient = scope:Switch(questStates.Claimed)({
                                            Default = eventStates.Gradient,
                                            [true] = Colors.Gradients.DarkGrey
                                        }),
                                        Disabled = isLocked,
                                        Interactable = true,
                                        Outlined = isSelected,

                                        [OnEvent("Activated")] = function()
                                            selectedChapter:set(peek(index))
                                        end
                                    })
                            end
                        )
                    }
                }),
                scope:StyledVirtualScroller({
                    Size = UDim2.fromScale(1, 1),
                    ItemCount = scope:Length(filteredQuestArray),
                    ItemHeight = 120,
                    ItemPadding = 12,
                    Gradient = eventStates.Gradient,

                    PaddingTop = UDim.new(0, 16),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16),

                    RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                        local questName = scope:KeyOf(filteredQuestArray, index, "Quest")
                        local questStates = scope:QuestDataProcessor({
                            Quest = questName,
                            Category = questCategory
                        })

                        return scope:QuestButton({
                            QuestStates = questStates,
                            Gradient = scope:Fallback(eventStates.Gradient, questStates.Gradient),
                            Navigation = scope:Computed(function(use)
                                return use(questName) == use(currentQuest) and use(selectedChapter) == 1
                            end)
                        })
                    end,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                })
            }
        })
    }
end
