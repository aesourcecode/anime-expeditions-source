local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

type Properties = {
    DataKey: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local battlepassInfo = scope:KeyOf(Dependencies.BattlepassData, props.DataKey, "BattlepassInfo")
    local description = scope:KeyOf(battlepassInfo, "Description")
    local gradient = scope:KeyOf(battlepassInfo, "Gradient")
    local rewards = scope:Fallback(scope:KeyOf(battlepassInfo, "Rewards"), {})
    local expPerLevel = scope:Fallback(
        scope:KeyOf(battlepassInfo, "ExpPerLevel"),
        Dependencies.Information.Battlepass.DefaultExpPerLevel
    )

    local battlepassData = scope:KeyOf(Dependencies.PlayerData, "BattlepassData", props.DataKey)
    local level = scope:TKeyOf(battlepassData, { "Level" }, 0)
    local exp = scope:TKeyOf(battlepassData, { "EXP" }, 0)
    local hasPremium = scope:KeyOf(battlepassData, "Premium")
    local claimHistory = scope:KeyOf(battlepassData, "Claimed")

    local maxLevel = scope:Length(rewards)
    local isMaxLevel = scope:IsEqual(level, maxLevel)

    local hasClaimableReward = scope:Computed(function(use, scope: typeof(scope))
        local claimHistory = use(claimHistory) or {}
        local hasPremium = use(hasPremium)
        local level = use(level) or 0

        if level > 0 then
            for rewardTier, tierHistory in claimHistory do
                if rewardTier == "Premium" and not hasPremium then
                    continue
                end
                for rewardIndex = 1, level do
                    local isClaimed = tierHistory[tostring(rewardIndex)]
                    if not isClaimed then
                        return true
                    end
                end
            end
        end
        return false
    end)
    local featuredRewardEntries = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(rewards)
        local maxLevel = #rewards
        local output = {}

        for _, tier in { "Premium", "Free" } do
            local featuredEntry

            for index = maxLevel, 1, -1 do
                local tierRewards = rewards[index]
                if not tierRewards then
                    continue
                end

                local rewardEntry: Types.RewardEntry = tierRewards[tier]
                if not rewardEntry then
                    continue
                end

                local asset = rewardEntry.Asset
                local assetType = Actions.GetAssetType(asset)

                if assetType == "Unit" or assetType == "Skin" then
                    featuredEntry = rewardEntry
                    break
                end
            end

            output[tier] = featuredEntry
        end
        return output
    end)

    return {
        DataKey = props.DataKey,
        Name = scope:Fallback(scope:KeyOf(battlepassInfo, "DisplayName"), props.DataKey),
        Description = description,
        HasDescription = scope:IsValid(description),
        Gradient = scope:Fallback(scope:KeyOf(Colors.Gradients, gradient), gradient, Colors.Gradients.Gold),

        EndTime = scope:KeyOf(battlepassInfo, "EndTime"),
        StartTime = scope:KeyOf(battlepassInfo, "StartTime"),

        Level = level,
        MaxLevel = maxLevel,
        Exp = exp,
        ExpPerLevel = expPerLevel,
        Maxed = isMaxLevel,
        Premium = hasPremium,
        PremiumProduct = scope:Fallback(scope:KeyOf(battlepassInfo, "PremiumProduct"), "PremiumBattlepass"),
        SkipProducts = scope:KeyOf(battlepassInfo, "SkipProducts"),

        Rewards = rewards,
        RewardCount = scope:Length(rewards),
        FeaturedRewardEntries = featuredRewardEntries,
        HasClaimableReward = hasClaimableReward,
        ClaimHistory = claimHistory,
        Data = battlepassData
    }
end

export type State = typeof(processor())
return processor
