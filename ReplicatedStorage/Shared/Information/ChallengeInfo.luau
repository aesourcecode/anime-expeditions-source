local ChallengeInfo = {}

export type ChallengeType = "Regular" | "Daily" | "Weekly"
export type ChallengeIndex = number | string
export type ChallengeInfo = {
    MaxModifiers: number,
    RefreshTime: number,
    Amount: number,

    DailyLimit: number?,
    IsDailyLimitShared: boolean?, -- Enable to share daily limit between all indexes
    CanAttemptAll: boolean?,
    IsRepeatable: boolean?
}

ChallengeInfo.MapBlacklist = {}

ChallengeInfo.ModifierBlacklist = {
    "NoFarms",
    "Mirror",
    "Traitless"
}

-- Saturday 12am EST
ChallengeInfo.TimeOffset = 0 --(60 * 60 * 24 * 2) + (60 * 60 * 4)

ChallengeInfo.DefaultResistances = {
    Element = {
        Positive = { 15, 100 },
        Negative = { 15, 65 }
    },

    PhysicalMagical = {
        Positive = { 55, 75 },
        Negative = { 15, 35 }
    }
}

ChallengeInfo.Info = {
    Regular = {
        MaxModifiers = 2,
        RefreshTime = 60 * 30,
        Amount = 3,

        DailyLimit = 10,
        IsDailyLimitShared = false,
        CanAttemptAll = true,
        IsRepeatable = true,
        Resistances = {}
    },

    Daily = {
        MaxModifiers = 2,
        RefreshTime = 60 * 60 * 24,
        Amount = 1,
        Resistances = {}
    },

    Weekly = {
        MaxModifiers = 2,
        RefreshTime = 60 * 60 * 24 * 7,
        Amount = 1,
        Resistances = {}
    }
}

function ChallengeInfo:GetChallengeInfo(challengeType: ChallengeType): ChallengeInfo?
    return ChallengeInfo.Info[challengeType]
end

function ChallengeInfo:VerifyChallengeType(challengeType: ChallengeType): boolean
    return ChallengeInfo.Info[challengeType] ~= nil
end

function ChallengeInfo:VerifyChallengeIndex(challengeType: ChallengeType, challengeIndex: number | string): boolean
    local info = ChallengeInfo:GetChallengeInfo(challengeType)
    if not info then
        return false
    end

    local index = tonumber(challengeIndex)
    if not index or index > info.Amount or index < 1 then
        return false
    end

    return true
end

function ChallengeInfo:GetResetKey(timestamp: number?, challengeType: ChallengeType): string
    local timestamp = timestamp and tonumber(timestamp) or os.time()
    local refreshTime = self.Info[challengeType].RefreshTime
    local currentTime = timestamp - self.TimeOffset
    return tostring(math.floor(currentTime / refreshTime))
end

function ChallengeInfo:GetDailyAttemptsLeft(
    dailyHistory: { [ChallengeIndex]: { [string]: number } },
    challengeType: ChallengeType,
    challengeIndex: ChallengeIndex?,
    timestamp: number?
): number
    local challengeTypeInfo = ChallengeInfo:GetChallengeInfo(challengeType)
    local availableAmount = challengeTypeInfo.DailyLimit
    if not availableAmount then
        return math.huge
    end

    -- If IsDailyLimitShared, check shared history index
    if challengeTypeInfo.IsDailyLimitShared then
        challengeIndex = "Shared"
    end

    -- Check ChallengeIndex specifically, if passed
    local currentKey = ChallengeInfo:GetResetKey(timestamp, "Daily")
    local challengeIndex = challengeIndex and tostring(challengeIndex)

    if challengeIndex then
        local indexHistory = dailyHistory[challengeIndex] or {}
        local currentAmount = indexHistory[currentKey] or 0
        availableAmount -= currentAmount
    else
        availableAmount *= challengeTypeInfo.Amount

        -- Check all ChallengeIndexes if none specified
        for challengeIndex = 1, challengeTypeInfo.Amount do
            local indexHistory = dailyHistory[tostring(challengeIndex)] or {}
            local currentAmount = indexHistory[currentKey] or 0
            availableAmount -= currentAmount
        end
    end
    return availableAmount
end

function ChallengeInfo:HasDailyAttempts(
    dailyHistory: { [ChallengeIndex]: { [string]: number } },
    challengeType: ChallengeType,
    challengeIndex: ChallengeIndex?,
    timestamp: number?
): boolean
    local availableAmount = ChallengeInfo:GetDailyAttemptsLeft(dailyHistory, challengeType, challengeIndex, timestamp)
    return availableAmount > 0
end

function ChallengeInfo:IsChallengeTypeAvailable(
    clearHistory: { [ChallengeType]: number },
    dailyHistory: { [ChallengeIndex]: { [string]: number } },
    challengeType: ChallengeType,
    timestamp: number?
): (boolean, string?)
    if not ChallengeInfo:HasDailyAttempts(dailyHistory, challengeType, nil, timestamp) then
        return false, "DailyLimit"
    end

    local challengeTypeInfo = ChallengeInfo:GetChallengeInfo(challengeType)
    if challengeTypeInfo.IsRepeatable then
        return true
    end

    local availableAmount = challengeTypeInfo.Amount
    for index, lastTimestamp in clearHistory do
        local lastKey = tonumber(ChallengeInfo:GetResetKey(lastTimestamp, challengeType))
        local currentKey = tonumber(ChallengeInfo:GetResetKey(timestamp, challengeType))

        if currentKey <= lastKey then
            availableAmount -= 1
        end
    end

    if challengeTypeInfo.CanAttemptAll then
        return availableAmount > 0
    end
    return availableAmount == challengeTypeInfo.Amount
end

function ChallengeInfo:IsChallengeAvailable(
    clearHistory: { [ChallengeType]: number },
    dailyHistory: { [ChallengeIndex]: { [string]: number } },
    challengeType: ChallengeType,
    challengeIndex: ChallengeIndex,
    timestamp: number?
): (boolean, string?)
    local isTypeAvailable, reason =
        ChallengeInfo:IsChallengeTypeAvailable(clearHistory, dailyHistory, challengeType, timestamp)
    if not isTypeAvailable then
        return false, reason or "ChallengeType"
    end
    if not ChallengeInfo:HasDailyAttempts(dailyHistory, challengeType, challengeIndex, timestamp) then
        return false, "DailyLimit"
    end

    local challengeKey = tostring(challengeIndex)
    local clearTime = clearHistory[challengeKey]

    if clearTime and not ChallengeInfo:GetChallengeInfo(challengeType).IsRepeatable then
        local lastKey = tonumber(ChallengeInfo:GetResetKey(clearTime, challengeType))
        local currentKey = tonumber(ChallengeInfo:GetResetKey(timestamp, challengeType))
        local isReset = currentKey > lastKey

        if not isReset then
            return false, "Challenge"
        end
    end
    return true
end

function ChallengeInfo:GetRemainingTimeFromType(challengeType: ChallengeType): number?
    if not ChallengeInfo.Info[challengeType] then
        return
    end

    local now = os.time() - self.TimeOffset
    local duration = ChallengeInfo.Info[challengeType].RefreshTime
    return duration - (now % duration)
end

return ChallengeInfo
