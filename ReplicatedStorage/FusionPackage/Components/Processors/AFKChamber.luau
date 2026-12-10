local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    SessionBoosts = require(Package.Components.Processors.SessionBoosts)
}

export type Properties = {
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local sessionBoosts = scope:SessionBoosts()
    local sessionData = scope:KeyOf(Dependencies.SessionData, "AFKChamber")
    local lastRewardTime = scope:KeyOf(sessionData, "LastRewardTime")

    local chamberInfo = Dependencies.Information.AFKChamber
    local baseClearRate = chamberInfo.BaseClearRate
    local minimumClearTime = chamberInfo.MinimumClearTime

    -- Selected Stage
    local selectedStage = scope:Fallback(
        scope:KeyOf(Dependencies.PlayerData, "AFKChamberData", "QueueData"),
        chamberInfo.DefaultQueueData
    )
    local isDefaultStage = scope:IsEqual(selectedStage, chamberInfo.DefaultQueueData)
    local mapStates = scope:QueueDataProcessor(scope:Merge(selectedStage, { ShowCompletedRewards = true }))

    local defaultFastestTime = Dependencies.Information.AFKChamber.DefaultCompletionData.FastestTime
    local fastestTime = scope:Switch(isDefaultStage)({
        [false] = mapStates.FastestTime,
        [true] = scope:Computed(function(use)
            local defaultFastestTime = use(defaultFastestTime) or 150
            local fastestTime = use(mapStates.FastestTime) or defaultFastestTime
            -- return math.min(fastestTime, defaultFastestTime)
            return fastestTime
        end)
    })

    -- Reward Interval
    local hasRobloxPlus = scope:PropertyOf(Players.LocalPlayer, "HasRobloxSubscription")
    local vipProductStates = scope:ProductProcessor({
        Asset = "VipGamepass"
    })
    local timeMultiplier = scope:Computed(function(use, scope: typeof(scope))
        local chamberBoost = use(sessionBoosts.Multipliers.AFKChamberBoost) or 0
        local baseClearRate = use(baseClearRate) or 100
        return (baseClearRate - (chamberBoost * 100)) / 100
    end)
    local rewardInterval = scope:Computed(function(use, scope: typeof(scope))
        local fastestTime = use(fastestTime)
        if fastestTime then
            local minimumClearTime = use(minimumClearTime) or 150
            local timeMultiplier = use(timeMultiplier) or 1
            return math.max(fastestTime, minimumClearTime) * timeMultiplier
        end
    end)

    return {
        Info = chamberInfo,
        GainedRewards = scope:KeyOf(sessionData, "Rewards"),

        HasRobloxPlus = hasRobloxPlus,
        IsVip = vipProductStates.HasPurchased,
        RewardInterval = rewardInterval,
        TimeMultiplier = timeMultiplier,
        ChamberBoost = sessionBoosts.Multipliers.AFKChamberBoost,

        LastRewardTime = lastRewardTime,
        TotalTime = scope:Computed(function(use, scope: typeof(scope))
            local lastRewardTime = use(lastRewardTime)
            local osTime = use(osTime)
            return osTime - lastRewardTime
        end),
        NextRewardTime = scope:Computed(function(use, scope: typeof(scope))
            local rewardInterval = use(rewardInterval)
            if rewardInterval then
                local lastRewardTime = use(lastRewardTime) or 0
                local osTime = use(osTime)
                return math.max(rewardInterval - (osTime - lastRewardTime), 0)
            end
            return 0
        end),

        SelectedStage = selectedStage,
        HasSelectedStage = scope:IsValid(selectedStage),
        MapStates = mapStates
    }
end

export type State = typeof(processor())
return processor
