local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")

local FlushScheduler = require(FusionPackage.Utils.ImportBatcher.FlushScheduler)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local scoped = Fusion.scoped
local peek = Fusion.peek
local deferred = {}
local pendingCleanupScopes = {}

-- Only used for the throttled cleanup path; replica updates drain through FlushScheduler
-- under its shared frame budget instead of one task.delay(0) thread per replica per
-- change.
local function defer(callback: (...any) -> nil, key: any, throttleTime: number?)
    if deferred[key] then
        return
    end

    deferred[key] = true

    task.delay(throttleTime or 0, function()
        deferred[key] = nil
        callback()
    end)
end

local pendingUpdates = {}
local drainUpdates = {}

local HookDrainer = {}

function HookDrainer:_flushSlice(deadline: number): boolean
    if next(drainUpdates) == nil then
        if next(pendingUpdates) == nil then
            return true
        end
        pendingUpdates, drainUpdates = drainUpdates, pendingUpdates
    end

    debug.profilebegin("HookReplicaToStateKey")

    for key, callback in drainUpdates do
        drainUpdates[key] = nil
        callback()

        if os.clock() >= deadline and next(drainUpdates) ~= nil then
            debug.profileend()
            return false
        end
    end

    debug.profileend()

    return next(pendingUpdates) == nil
end

local function queueUpdate(key: any, callback: () -> ())
    if pendingUpdates[key] ~= nil or drainUpdates[key] ~= nil then
        return
    end

    pendingUpdates[key] = callback
    FlushScheduler.Enqueue(HookDrainer)
end

Nodes.HOOK_REPLICA_TO_STATE_KEY:Connect(function(
    replica: ReplicaClient.Replica,
    state: Fusion.Value<any>,
    key: any,
    throttleTime: number?
)
    local scope = scoped(Fusion)
    local value = scope:Value()
    local active = true

    -- Add replica value to state
    local currentState = peek(state) or {}
    currentState[key] = value
    state:set(currentState)

    local function updateState()
        if not active then
            return
        end
        local replicaData = replica.Data
        value:set(replicaData)
    end
    queueUpdate(replica, updateState)

    local connection = replica:OnChange(function(
        action: "Set" | "SetValues" | "TableInsert" | "TableRemove",
        path: { any }
    )
        queueUpdate(replica, updateState)
    end)

    return function()
        if not active then
            return
        end
        active = false

        if currentState[key] == value then
            currentState[key] = nil
        end
        connection:Disconnect()

        -- Coalesce the publication, but retain every removed replica's scope.
        local cleanupScopes = pendingCleanupScopes[state]
        if not cleanupScopes then
            cleanupScopes = {}
            pendingCleanupScopes[state] = cleanupScopes
        end
        table.insert(cleanupScopes, scope)

        defer(function()
            pendingCleanupScopes[state] = nil
            state:set(currentState)

            for _, removedScope in cleanupScopes do
                removedScope:doCleanup()
            end
        end, state, throttleTime)
    end
end)
