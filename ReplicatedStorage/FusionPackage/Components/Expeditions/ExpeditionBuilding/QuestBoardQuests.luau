local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local QuestBoardProcessor = require(Package.Components.Processors.Expeditions.QuestBoard)
local Components = {
    Bar = require(Package.Components.Base.Bar),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    QuestButton = require(Package.Components.Menu.Quests.StandaloneButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing)
}

type Properties = DarkGrayScrollingFrame.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    QuestBoardStates: QuestBoardProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    BackgroundTransparency = 1,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates: ExpeditionBuildingProcessor.State = props.BuildingStates
    local questBoardStates: QuestBoardProcessor.State = props.QuestBoardStates
    local categoryStates = scope:QuestCategoryProcessor({
        Category = "Expedition_Weekly"
    })
    local rerollUpgradeRequirement = scope:KeyOf(buildingStates.Info, "Functions", "RerollQuest", "RequiredUpgrade")
    local isRerollLocked = scope:IsLessThan(buildingStates.Upgrade, rerollUpgradeRequirement)
    local questRerollCost = scope:Computed(function(use)
        return {
            Asset = "Gold",
            Amount = Dependencies.Information.Expeditions.Milestones:GetQuestRerollCost()
        }
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onRerollQuest(questName: string)
        Actions.ExpeditionBuilding_RerollQuest(questName)
    end

    props.Gradient = nil
    return scope:DarkGrayScrollingFrame(Utils.merge(
        props,
        {
            Content = {
                props.Content,

                scope:ForPairs(
                    scope:StableKeys(categoryStates.QuestArray),
                    function(use, scope: typeof(scope), index: number)
                        local arrayData = scope:KeyOf(categoryStates.QuestArray, index)
                        local questStates = scope:QuestDataProcessor({
                            Quest = scope:KeyOf(arrayData, "Quest"),
                            Category = categoryStates.Category
                        })

                        return index,
                            scope:QuestButton({
                                QuestStates = questStates,
                                Gradient = gradient,
                                LayoutOrder = index,

                                RerollCost = questRerollCost,
                                OnReroll = scope:Computed(function(use)
                                    if use(isRerollLocked) then
                                        return
                                    end

                                    return onRerollQuest
                                end)
                            })
                    end
                )
            }
        } :: Properties
    ))
end
