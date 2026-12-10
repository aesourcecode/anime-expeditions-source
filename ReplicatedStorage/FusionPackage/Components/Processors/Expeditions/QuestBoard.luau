local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
export type Properties = {
    Project: Fusion.UsedAs<string>?,
    BuildingStates: ExpeditionBuildingProcessor.State,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local buildingStates = props.BuildingStates

    local milestoneInfo = Dependencies.Information.Expeditions.Milestones
    local expPerMilestone = milestoneInfo.MilestoneMaxExp
    local milestoneCount = milestoneInfo.MilestoneMaxLevel
    local questMilestoneReward = milestoneInfo.QuestMilestoneReward
    local gamemodeMilestoneReward = milestoneInfo.GamemodeMilestoneReward
    local questCategory = milestoneInfo.QuestCategory
    local milestoneRewards = milestoneInfo.Rewards
    local totalMaxExp = milestoneCount * expPerMilestone

    -- Reset Time
    local osTime = scope:OsTime()
    local lastResetKey = scope:TKeyOf(buildingStates.Data, { "LastResetKey" }, 0)
    local currentResetKey = scope:Computed(function(use)
        local osTime = use(osTime) or os.time()
        return Dependencies.Information.Expeditions.Milestones:GetResetKey(osTime)
    end)

    -- States
    local isDataInvalid = scope:IsLessThan(lastResetKey, currentResetKey)
    local milestoneData = scope:Switch(isDataInvalid)({
        Default = buildingStates.Data,
        [true] = {}
    })
    local currentExp = scope:KeyOf(milestoneData, "Exp")
    local currentMilestone = scope:KeyOf(milestoneData, "Milestone")
    local claimedMilestones = scope:KeyOf(milestoneData, "ClaimedMilestones")

    local totalExp = scope:Computed(function(use)
        local currentMilestone = use(currentMilestone) or 0
        local currentExp = use(currentExp) or 0
        return math.clamp(currentMilestone * expPerMilestone + currentExp, 0, totalMaxExp)
    end)

    return {
        MilestoneInfo = milestoneInfo,
        ExpPerMilestone = expPerMilestone,
        MilestoneCount = milestoneCount,
        MilestoneRewards = milestoneRewards,
        QuestMilestoneReward = questMilestoneReward,
        GamemodeMilestoneReward = gamemodeMilestoneReward,

        TotalMaxExp = totalMaxExp,
        TotalExp = totalExp,
        CurrentExp = currentExp,
        CurrentMilestone = currentMilestone,
        ClaimedMilestones = claimedMilestones
    }
end

export type State = typeof(processor())
return processor
