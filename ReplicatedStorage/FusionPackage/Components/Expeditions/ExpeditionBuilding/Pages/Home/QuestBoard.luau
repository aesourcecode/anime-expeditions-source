local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    BuildingStats = require(Package.Components.Expeditions.ExpeditionBuilding.BuildingStats),
    BuildingResources = require(Package.Components.Expeditions.ExpeditionBuilding.BuildingResources),
    QuestBoardQuests = require(Package.Components.Expeditions.ExpeditionBuilding.QuestBoardQuests),
    QuestBoardMilestones = require(Package.Components.Expeditions.ExpeditionBuilding.QuestBoardMilestones),
    QuestBoardResetTimer = require(Package.Components.Expeditions.ExpeditionBuilding.QuestBoardResetTimer),
    QuestBoardProcessor = require(Package.Components.Processors.Expeditions.QuestBoard)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local questBoardStates = scope:QuestBoardProcessor(props)

    local props = Utils.merge(props, { QuestBoardStates = questBoardStates })
    return {
        scope:QuestBoardResetTimer(props),
        scope:QuestBoardMilestones(props),
        scope:QuestBoardQuests(Utils.merge(props, {
            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }))
    }
end
