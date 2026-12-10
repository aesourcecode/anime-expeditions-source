local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek

ReplicaClient.OnNew("TimerData", function(replica: ReplicaClient.Replica)
    local parentReplica = replica.Parent
    if not parentReplica then
        return
    end

    local timers = peek(Dependencies.Timers)
    local parentId = tostring(parentReplica.Id)
    local parentTimerState = timers[parentId]

    if not parentTimerState then
        local scope = Fusion.scoped(Fusion, State)
        parentTimerState = scope:Value({})

        timers[parentId] = parentTimerState
        Dependencies.Timers:set(timers)

        parentReplica.Maid:Add(function()
            scope:doCleanup()
            timers[parentId] = nil
            Dependencies.Timers:set(timers)
        end)
    end

    Nodes.METER_REPLICA_RECEIVED:FireSelf(replica, parentId)

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, parentTimerState, tostring(replica.Id)))
end)
