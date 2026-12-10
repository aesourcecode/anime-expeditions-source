local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local ClientData = require(FusionPackage.ClientData)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local peek = Fusion.peek
local playerDataReplica
local deferred = {}

-- Defer updates
local function defer(callback: (...any) -> nil, key: any, throttleTime: number?)
    if deferred[key] then
        return
    end

    deferred[key] = true

    task.delay(throttleTime or 0, function()
        deferred[key] = false
        callback()
    end)
end

Nodes.HOOK_REPLICA_TO_STATE:Connect(function(
    replica: ReplicaClient.Replica,
    state: Fusion.Value<any>,
    key: any,
    throttleTime: number?,
    isBenchmarking: boolean?
)
    local replicaData = replica.Data
    local throttleTime = throttleTime or 0
    local deferredThread

    local lastUpdateTime = 0

    local function updateState()
        local now = os.clock()
        lastUpdateTime = now
        if key then
            local currentState = peek(state) or {}
            currentState[key] = replicaData
            state:set(currentState)
        else
            state:set(replicaData)
        end
        if isBenchmarking then
            print(os.clock() - now)
        end
    end
    updateState()

    -- Leading-edge throttle: an isolated change (e.g. a single currency award) applies on
    -- the same frame instead of waiting out the full throttle window; only rapid
    -- successive changes are coalesced to the trailing edge. This keeps the reduced
    -- republish rate from ever making the UI feel like it "missed" a data change.
    local function defer(callback)
        if deferredThread then
            return
        end

        local sinceLast = os.clock() - lastUpdateTime
        local delayTime = math.max(throttleTime - sinceLast, 0)

        deferredThread = task.delay(delayTime, function()
            deferredThread = nil
            callback()
        end)
    end

    local connection = replica:OnChange(function(
        action: "Set" | "SetValues" | "TableInsert" | "TableRemove",
        path: { any }
    )
        defer(updateState)
    end)

    return function()
        connection:Disconnect()

        if deferredThread then
            pcall(task.cancel, deferredThread)
            deferredThread = nil
        end

        defer(function()
            if key then
                local currentState = peek(state) or {}
                currentState[key] = nil
                state:set(currentState)
            else
                if peek(state) == replicaData then
                    state:set(nil)
                end
            end
        end)
    end
end)

Nodes.HOOK_NODE_VALUE:Connect(function(Node: Nodes.NodePoint, state: Fusion.Value<any>)
    local function updateState(newValue: any)
        state:set(newValue)
    end

    local connection = Node.Signal:Connect(updateState)
    updateState(Node:Get())

    return function()
        connection:Disconnect()
    end
end)

local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local playerDataReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()
ClientData.Player:Set(playerDataReplica)
Dependencies.PlayerData:set(playerDataReplica.Data)
-- Every set of this state re-runs ALL computeds that depend on the whole PlayerData table
-- (Fusion treats tables as always-changed). During waves the replica changes
-- near-continuously, so 30 Hz republishing meant 30 full UI recomputes per second. 10 Hz
-- matches the ImportBatcher cadence used for the per-key states and is visually
-- indistinguishable for counters.
Nodes.HOOK_REPLICA_TO_STATE:FireSelf(playerDataReplica, Dependencies.PlayerData, nil, 1 / 10)
