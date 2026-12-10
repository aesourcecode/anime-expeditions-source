local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek

ReplicaClient.OnNew("GameZone", function(replica: ReplicaClient.Replica)
    local parentReplica = replica.Parent
    if not parentReplica then
        return
    end

    local zones = peek(Dependencies.Zones)
    local parentId = tostring(parentReplica.Id)
    local parentZoneState = zones[parentId]

    if not parentZoneState then
        local scope = Fusion.scoped(Fusion, State)
        parentZoneState = scope:Value({})

        zones[parentId] = parentZoneState
        Dependencies.Zones:set(zones)

        parentReplica.Maid:Add(function()
            scope:doCleanup()
            zones[parentId] = nil
            Dependencies.Zones:set(zones)
        end)
    end

    Nodes.METER_REPLICA_RECEIVED:FireSelf(replica, parentId)

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, parentZoneState, tostring(replica.Id)))
end)
