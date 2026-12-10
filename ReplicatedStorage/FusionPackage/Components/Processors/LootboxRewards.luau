local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local LootboxRewards = require(ReplicatedStorage.Shared.LootboxRewards)
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Asset: Fusion.UsedAs<string>,
    Rewards: Fusion.UsedAs<{}?>,
    DailyData: Fusion.UsedAs<{}?>?,
    Timestamp: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- Reward configuration and replicated progress
    local dailyData = props.DailyData
        or scope:TKeyOf(Dependencies.PlayerData, {
            "LootboxData",
            props.Asset,
            "Daily"
        })
    local rewardPlan = scope:Computed(function(use)
        return LootboxRewards.CreatePlan(use(props.Rewards) or {})
    end)

    -- Recompute at UTC rollover even while the menu stays open without a data update.
    local timestamp = props.Timestamp or scope:OsTime()
    local resetKey = scope:Computed(function(use)
        local timeNow = if props.Timestamp then use(timestamp) else workspace:GetServerTimeNow()
        use(timestamp)
        return LootboxRewards.GetResetKey(timeNow)
    end)

    return scope:Computed(function(use)
        local plan = use(rewardPlan)
        if not plan then
            return use(props.Rewards) or {}
        end
        return LootboxRewards.GetRewards(plan, use(dailyData), use(resetKey), true)
    end)
end
