local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek

ReplicaClient.OnNew("MeterData", function(replica: ReplicaClient.Replica)
    local parentReplica = replica.Parent
    if not parentReplica then
        return
    end

    local meters = peek(Dependencies.Meters)
    local parentId = tostring(parentReplica.Id)
    local parentMeterState = meters[parentId]

    if not parentMeterState then
        local scope = Fusion.scoped(Fusion, State)
        parentMeterState = scope:Value({})

        meters[parentId] = parentMeterState
        Dependencies.Meters:set(meters)

        parentReplica.Maid:Add(function()
            scope:doCleanup()
            meters[parentId] = nil
            Dependencies.Meters:set(meters)
        end)
    end

    Nodes.METER_REPLICA_RECEIVED:FireSelf(replica, parentId)

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, parentMeterState, tostring(replica.Id)))
end)
