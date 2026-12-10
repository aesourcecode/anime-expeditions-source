--[[
    Budget-aware datastore request wrapper, self-contained so the tournament
    system does not depend on a matching version of the shared Utils module.

    - Waits for request budget before every attempt (with a small jitter so
      concurrent waiters don't wake up in lockstep).
    - Serializes write-type requests through a per-type gate with minimum
      spacing, so parallel coroutines can't race the same per-server write
      budget and trip StandardWriteGameServerThrottled.
    - Retries with exponential backoff + full jitter; throttle errors get a
      much larger backoff floor ("lazy" mode - requests get plenty of time).

    Returns (success, callbackResult). With `Thread = true` returns the thread.
]]

local DataStoreService = require(game.ServerStorage.Modules.CloudServices).DataStoreService
local RunService = game:GetService("RunService")

export type RequestParams = {
    RequestType: Enum.DataStoreRequestType,
    MaxWait: number?,
    Thread: boolean?,
    MaxRepeats: number?,
    RepeatDelay: number?,
    Blockoff: number?,
    MaxDelay: number?,
    OnCallbackFailed: ((errorMessage: any) -> ())?
}

local DEFAULT_MAX_WAIT = 30
local DEFAULT_REPEAT_DELAY = 2
local DEFAULT_BLOCKOFF = 2
local DEFAULT_MAX_DELAY = 30
local THROTTLE_BASE_DELAY = 8

-- Only one in-flight request per write-type at a time, with minimum spacing between
-- consecutive requests of the same type
local GATE_SPACING = {
    [Enum.DataStoreRequestType.SetIncrementAsync] = 0.3,
    [Enum.DataStoreRequestType.UpdateAsync] = 0.3,
    [Enum.DataStoreRequestType.SetIncrementSortedAsync] = 0.3,
    [Enum.DataStoreRequestType.GetSortedAsync] = 0.35
}

local Gates = {} -- [RequestType] = { NextTicket: number, NowServing: number, LastAt: number }

local DatastoreRetry = {}

local function isThrottleError(err: any): boolean
    local text = string.lower(tostring(err))
    return string.find(text, "throttle", 1, true) ~= nil
        or string.find(text, "too many", 1, true) ~= nil
        or string.find(text, "429", 1, true) ~= nil
        or string.find(text, "request limit", 1, true) ~= nil
end

local function acquireGate(requestType)
    local spacing = GATE_SPACING[requestType]
    if not spacing then
        return nil
    end

    local gate = Gates[requestType]
    if not gate then
        gate = { NextTicket = 0, NowServing = 0, LastAt = 0 }
        Gates[requestType] = gate
    end

    local ticket = gate.NextTicket
    gate.NextTicket += 1

    while gate.NowServing ~= ticket do
        task.wait(0.05)
    end

    local sinceLast = os.clock() - gate.LastAt
    if sinceLast < spacing then
        task.wait(spacing - sinceLast + math.random() * 0.1)
    end

    return gate
end

local function releaseGate(gate)
    if not gate then
        return
    end
    gate.LastAt = os.clock()
    gate.NowServing += 1
end

function DatastoreRetry.Request(callback: (() -> any)?, params: RequestParams): (boolean, any)
    if not RunService:IsServer() then
        return false, nil
    end
    if not params or not params.RequestType then
        return false, nil
    end

    local maxWait = params.MaxWait or DEFAULT_MAX_WAIT
    local startTime = os.clock()

    local function waitForBudget(): boolean
        while DataStoreService:GetRequestBudgetForRequestType(params.RequestType) <= 0 do
            if maxWait and os.clock() - startTime > maxWait then
                return false
            end
            task.wait(0.15 + math.random() * 0.2)
        end
        return true
    end

    local function run(): (boolean, any)
        if not callback then
            return waitForBudget(), nil
        end

        local maxAttempts = params.MaxRepeats or 3
        local repeatDelay = params.RepeatDelay or DEFAULT_REPEAT_DELAY
        local blockoff = params.Blockoff or DEFAULT_BLOCKOFF
        local maxDelay = params.MaxDelay or DEFAULT_MAX_DELAY
        local success, result = false, nil

        for attempt = 1, maxAttempts do
            -- Queue slot first, budget second: the budget check must happen right before
            -- the call (a pre-queue check goes stale), and when budget refills only one
            -- queued write fires per spacing instead of the herd
            local gate = acquireGate(params.RequestType)
            if not waitForBudget() then
                releaseGate(gate)
                break
            end

            success, result = pcall(callback)
            releaseGate(gate)

            if success then
                return true, result
            end

            if params.OnCallbackFailed then
                task.spawn(params.OnCallbackFailed, result)
            end

            if attempt < maxAttempts then
                -- Exponential backoff with full jitter; throttled requests wait
                -- considerably longer before trying again
                local base = repeatDelay * blockoff ^ (attempt - 1)
                if isThrottleError(result) then
                    base = math.max(base, THROTTLE_BASE_DELAY * attempt)
                end
                local delay = math.min(base, maxDelay) * (0.5 + math.random())
                task.wait(delay)
            end
        end

        return false, result
    end

    if params.Thread then
        return task.spawn(run) :: any
    end
    return run()
end

return DatastoreRetry
