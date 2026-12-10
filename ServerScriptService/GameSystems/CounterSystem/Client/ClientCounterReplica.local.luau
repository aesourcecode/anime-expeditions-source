local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek

ReplicaClient.OnNew("CounterData", function(replica: ReplicaClient.Replica)
    local parentReplica = replica.Parent
    if not parentReplica then
        return
    end

    local counters = peek(Dependencies.Counters)
    local parentId = tostring(parentReplica.Id)
    local parentCounterState = counters[parentId]

    if not parentCounterState then
        local scope = Fusion.scoped(Fusion, State)
        parentCounterState = scope:Value({})

        counters[parentId] = parentCounterState
        Dependencies.Counters:set(counters)

        parentReplica.Maid:Add(function()
            scope:doCleanup()
            counters[parentId] = nil
            Dependencies.Counters:set(counters)
        end)
    end

    Nodes.METER_REPLICA_RECEIVED:FireSelf(replica, parentId)

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, parentCounterState, tostring(replica.Id)))
end)
