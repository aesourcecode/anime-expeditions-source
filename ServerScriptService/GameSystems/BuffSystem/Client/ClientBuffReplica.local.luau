local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek

ReplicaClient.OnNew("BuffData", function(replica: ReplicaClient.Replica)
    local parentReplica = replica.Parent
    if not parentReplica then
        return
    end

    local buffs = peek(Dependencies.Buffs)
    local parentId = tostring(parentReplica.Id)
    local parentBuffState = buffs[parentId]

    if not parentBuffState then
        local scope = Fusion.scoped(Fusion, State)
        parentBuffState = scope:Value({})

        buffs[parentId] = parentBuffState
        Dependencies.Buffs:set(buffs)

        parentReplica.Maid:Add(function()
            scope:doCleanup()
            buffs[parentId] = nil
            Dependencies.Buffs:set(buffs)
        end)
    end

    Nodes.BUFF_REPLICA_RECEIVED:FireSelf(replica, parentId)

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, parentBuffState, tostring(replica.Id)))
end)
