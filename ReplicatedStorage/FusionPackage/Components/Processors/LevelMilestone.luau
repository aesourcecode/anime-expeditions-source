local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = {
    Index: Fusion.UsedAs<number>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local maxMilestoneCount = Dependencies.Information.LevelMilestones.MaxMilestoneCount
    local levelsPerMilestone = Dependencies.Information.LevelMilestones.MilestoneEvery
    local requiredLevel = scope:Computed(function(use, scope: typeof(scope))
        local levelsPerMilestone = use(levelsPerMilestone) or 5
        local index = use(props.Index) or 1
        return index * levelsPerMilestone
    end)
    local rewards = scope:Computed(function(use, scope: typeof(scope))
        local requiredLevel = use(requiredLevel)
        return Dependencies.Information.LevelMilestones:GetRewardsForLevel(requiredLevel)
    end)
    local rewardCount = scope:Length(rewards)
    local hasRewards = scope:IsFilled(rewards)

    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local isUnlocked = scope:Computed(function(use, scope: typeof(scope))
        local requiredLevel = use(requiredLevel) or 1
        local playerLevel = use(playerLevel) or 0
        return playerLevel >= requiredLevel
    end)

    local dataKey = scope:Computed(function(use, scope: typeof(scope))
        local requiredLevel = use(requiredLevel)
        return `Level{requiredLevel}`
    end)
    local claimedMilestones = scope:KeyOf(Dependencies.PlayerData, "LevelMilestones", "Claimed")
    local isClaimed = scope:KeyOf(claimedMilestones, dataKey)

    return {
        Rewards = rewards,
        RewardCount = rewardCount,
        HasRewards = hasRewards,

        MilestoneCount = maxMilestoneCount,
        LevelsPerMilestone = levelsPerMilestone,
        RequiredLevel = requiredLevel,
        PlayerLevel = playerLevel,
        Unlocked = isUnlocked,
        ClaimedMilestones = claimedMilestones,
        Claimed = isClaimed
    }
end

export type State = typeof(processor())
return processor
