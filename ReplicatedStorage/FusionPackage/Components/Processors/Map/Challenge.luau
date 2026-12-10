local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    ChallengeTypeProcessor = require(Package.Components.Processors.Map.ChallengeType)
}

type Properties = {
    ChallengeType: Fusion.UsedAs<string>,
    ChallengeIndex: Fusion.UsedAs<number>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    local challengeType = scope:KeyOf(props, "ChallengeType")
    local challengeIndex = scope:KeyOf(props, "ChallengeIndex")
    local challengeData = scope:KeyOf(Dependencies.ChallengeData, challengeType, challengeIndex)
    local challengeTypeStates = scope:ChallengeTypeProcessor({
        Type = challengeType,
        Index = challengeIndex
    })

    -- Map
    local mapName = scope:TKeyOf(props, { "MapName" }, scope:KeyOf(challengeData, "MapName"))
    local actName = scope:TKeyOf(props, { "ActName" }, scope:KeyOf(challengeData, "ActName"))
    local difficulty = scope:TKeyOf(props, { "Difficulty" }, scope:KeyOf(challengeData, "Difficulty"))

    local mapInfo = scope:Computed(function(use, scope: typeof(scope))
        local mapName = use(mapName)
        return Dependencies.Information.Maps:GetMapData("Story", mapName)
    end)
    local actInfo = scope:Computed(function(use, scope: typeof(scope))
        local mapName = use(mapName)
        local actName = use(actName)
        return Dependencies.Information.Maps:GetActData("Story", mapName, actName)
    end)
    local gamemodeDisplayName = scope:Output(string.format, "%s Challenge #%i", challengeType, challengeIndex)

    -- Rewards
    local rewards = scope:Computed(function(use, scope: typeof(scope))
        local challengeType = use(challengeType)
        local challengeIndex = use(challengeIndex)

        return Dependencies.Information.StageDrops:GetDrops({
            Gamemode = "Challenge",
            ChallengeType = challengeType,
            ChallengeIndex = challengeIndex
        })
    end)
    local hasRewards = scope:IsFilled(rewards)

    -- Buffed Rewards
    local weekendEvent = scope:KeyOf(Shared.Events, "WeekendEvent")
    local buffedRewards = scope:Computed(function(use, scope: typeof(scope))
        local isActive = use(challengeTypeStates.IsWeekendEventActive)
        local rewards = use(rewards)

        if isActive then
            local weekendEvent = use(use(weekendEvent))
            return weekendEvent:GetBuffedRewardEntries(Utils.deepCopy(rewards))
        end
        return rewards
    end)

    -- Modifiers
    local modifiers = scope:TKeyOf(props, { "Modifiers" }, scope:TKeyOf(challengeData, { "Modifiers" }, {}))
    local modifierCount = scope:Length(modifiers)
    local hasModifiers = scope:IsFilled(modifiers)

    -- Resistances
    local resistances = scope:TKeyOf(props, { "Resistances" }, scope:TKeyOf(challengeData, { "Resistances" }, {}))

    -- Availability
    local osTime = scope:TKeyOf(props, { "ChallengeStartTime" }, challengeTypeStates.OsTime)
    local isAvailable = scope:Computed(function(use)
        local clearHistory = use(challengeTypeStates.ClearHistory) or {}
        local dailyClearHistory = use(challengeTypeStates.DailyClearHistory) or {}
        local challengeType = use(challengeTypeStates.Type)
        local challengeIndex = use(challengeIndex)
        local osTime = use(osTime)

        return Dependencies.Information.ChallengeInfo:IsChallengeAvailable(
            clearHistory,
            dailyClearHistory,
            challengeType,
            challengeIndex,
            osTime
        )
    end)
    local dailyAttemptsLeft = scope:Computed(function(use)
        local dailyClearHistory = use(challengeTypeStates.DailyClearHistory) or {}
        local challengeType = use(challengeTypeStates.Type)
        local challengeIndex = use(challengeIndex)
        local osTime = use(osTime)

        return Dependencies.Information.ChallengeInfo:GetDailyAttemptsLeft(
            dailyClearHistory,
            challengeType,
            challengeIndex,
            osTime
        )
    end)
    local hasDailyAttempts = scope:IsGreaterThan(dailyAttemptsLeft, 0)

    -- Reset Time
    local timeOffset = Dependencies.Information.ChallengeInfo.TimeOffset
    local dailyRefreshTime = Dependencies.Information.ChallengeInfo.Info.Daily.RefreshTime
    local timeUntilReset = scope:Computed(function(use, scope: typeof(scope))
        local hasDailyAttempts = use(hasDailyAttempts)
        local refreshTime = if hasDailyAttempts then use(challengeTypeStates.RefreshTime) else dailyRefreshTime
        local osTime = use(osTime) or 0
        local currentTime = osTime - timeOffset
        return refreshTime - currentTime % refreshTime
    end)

    local challengeStates = Utils.merge(challengeTypeStates, {
        MapInfo = mapInfo,
        ActInfo = actInfo,
        Index = challengeIndex,
        Gamemode = "Challenge",
        GamemodeGradient = challengeTypeStates.Gradient,
        GamemodeDisplayName = gamemodeDisplayName,
        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty,
        Difficulties = {},

        Rewards = buffedRewards,
        HasRewards = hasRewards,

        GameModifiers = modifiers,
        HasGameModifiers = hasModifiers,
        ModifierCount = modifierCount,
        EnemyResistances = resistances,

        Available = isAvailable,
        TimeUntilReset = timeUntilReset,
        DailyAttemptsLeft = dailyAttemptsLeft,
        HasDailyAttempts = hasDailyAttempts,
        OsTime = osTime
    })
    return Utils.merge(scope:MapProcessor(challengeStates), challengeStates)
end

export type State = typeof(processor())
return processor
