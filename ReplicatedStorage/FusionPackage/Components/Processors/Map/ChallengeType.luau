local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Type: Fusion.UsedAs<string>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local timeOffset = Dependencies.Information.ChallengeInfo.TimeOffset
    local dailyRefreshTime = Dependencies.Information.ChallengeInfo.Info.Daily.RefreshTime

    local challenges = scope:KeyOf(Dependencies.ChallengeData, props.Type)
    local typeInfo = scope:KeyOf(Dependencies.Information.ChallengeInfo.Info, props.Type)

    -- Clear History + Refreshing
    local refreshTime = scope:KeyOf(typeInfo, "RefreshTime")
    local clearHistory = scope:KeyOf(Dependencies.PlayerData, "ChallengeData", "ClearHistory", props.Type)
    local dailyClearHistory = scope:KeyOf(Dependencies.PlayerData, "ChallengeData", "DailyClearHistory", props.Type)

    local isTypeAvailable = scope:Computed(function(use)
        local clearHistory = use(clearHistory) or {}
        local dailyClearHistory = use(dailyClearHistory) or {}
        local challengeType = use(props.Type)
        local osTime = use(osTime)
        if not challengeType then
            return false
        end

        return Dependencies.Information.ChallengeInfo:IsChallengeTypeAvailable(
            clearHistory,
            dailyClearHistory,
            challengeType,
            osTime
        )
    end)

    local _isCleared = scope:Not(isTypeAvailable)
    local totalCount = scope:Length(challenges)
    local stableKeys = scope:Computed(function(use, scope: typeof(scope))
        local totalCount = use(totalCount) or 0
        return table.create(totalCount, true)
    end)

    -- Daily Limit
    local dailyLimit = scope:KeyOf(typeInfo, "DailyLimit")
    local isDailyLimitShared = scope:KeyOf(typeInfo, "IsDailyLimitShared")
    local dailyAttemptsLeft = scope:Computed(function(use)
        local dailyClearHistory = use(dailyClearHistory) or {}
        local challengeType = use(props.Type)
        local osTime = use(osTime)
        if not challengeType then
            return 0
        end

        return Dependencies.Information.ChallengeInfo:GetDailyAttemptsLeft(
            dailyClearHistory,
            challengeType,
            nil,
            osTime
        )
    end)
    local hasDailyAttempts = scope:IsGreaterThan(dailyAttemptsLeft, 0)
    local timeUntilReset = scope:Computed(function(use, scope: typeof(scope))
        local hasDailyAttempts = use(hasDailyAttempts)
        local refreshTime = if hasDailyAttempts then use(refreshTime) else dailyRefreshTime
        local osTime = use(osTime) or 0
        local currentTime = osTime - timeOffset
        return refreshTime - currentTime % refreshTime
    end)

    -- Boost Event
    local weekendEvent = scope:KeyOf(Shared.Events, "WeekendEvent")

    local isEventTypeAllowed = scope:Computed(function(use)
        local weekendEvent = use(use(weekendEvent))
        local challengeType = use(props.Type)
        return table.find(weekendEvent.AllowedChallengeTypes, challengeType) ~= nil
    end)
    local isWeekendEventActive = scope:Computed(function(use)
        if use(isEventTypeAllowed) then
            local weekendEvent = use(use(weekendEvent))
            local osTime = use(osTime)
            return weekendEvent:IsActive(osTime, Dependencies.Information.Update)
        end
        return false
    end)
    local gradient = scope:Switch(isTypeAvailable)({
        Default = Colors.Gradients.Grey,
        [true] = scope:Switch(props.Type)({
            Regular = Colors.Gradients.BrightBlue,
            Daily = Colors.Gradients.Green,
            Weekly = Colors.Gradients.BrightPurple
        })
    })

    return {
        Type = props.Type,
        ClearHistory = clearHistory,
        RefreshTime = refreshTime,
        OsTime = osTime,

        TimeUntilReset = timeUntilReset,
        Challenges = challenges,
        TotalCount = totalCount,
        Available = isTypeAvailable,
        StableKeys = stableKeys,
        IsWeekendEventActive = isWeekendEventActive,

        -- Daily Limit
        DailyLimit = dailyLimit,
        DailyClearHistory = dailyClearHistory,
        DailyAttemptsLeft = dailyAttemptsLeft,
        HasDailyAttempts = hasDailyAttempts,
        IsDailyLimitShared = isDailyLimitShared,

        -- Styling
        Gradient = gradient
    }
end

export type State = typeof(processor())
return processor
