local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SyncedTime = ReplicatedStorage:FindFirstChild("SyncedTime")
local ServerTime = SyncedTime and SyncedTime:FindFirstChild("ServerTime")
local isRunning = RunService:IsRunning()

local Fusion = require("@packages/Fusion")

local timeStates: {
    [any]: {
        Scope: Fusion.Scope,
        State: Fusion.Value<number>,
        DepedentCount: number
    }
} =
    {}

local function getServerTime(refreshInterval: number): number
    local backup = os.time()
    local output = backup

    local serverTime = isRunning and ServerTime and ServerTime.Value ~= 0 and ServerTime.Value
    if serverTime then
        output = serverTime
    end

    output -= output % refreshInterval
    return output
end

local function getState(externalScope: Fusion.Scope, refreshInterval: number?)
    local refreshInterval = refreshInterval or 1
    local stateKey = refreshInterval
    local timeState = timeStates[stateKey]

    if not timeState then
        local scope = Fusion.scoped(Fusion)
        local lastTime = getServerTime(refreshInterval)
        local value = scope:Value(getServerTime(refreshInterval))

        table.insert(
            scope,
            RunService.Heartbeat:Connect(function()
                local now = getServerTime(refreshInterval)
                if now ~= lastTime then
                    value:set(now)
                    lastTime = now
                end
            end)
        )

        timeState = {
            Scope = scope,
            State = value,
            DepedentCount = 0
        }
        timeStates[stateKey] = timeState
    end

    timeState.DepedentCount += 1

    table.insert(externalScope, function()
        timeState.DepedentCount -= 1

        if timeState.DepedentCount <= 0 then
            timeState.Scope:doCleanup()
            timeStates[stateKey] = nil
        end
    end)
    return timeState.State
end

return function(scope: Fusion.Scope, refreshInterval: number?): Fusion.Value<number>
    return getState(scope)
end
