local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek

ReplicaClient.OnNew("CooldownData", function(replica: ReplicaClient.Replica)
    local parentReplica = replica.Parent
    if not parentReplica then
        return
    end

    local cooldowns = peek(Dependencies.Cooldowns)
    local parentId = replica.Data.ParentID or tostring(parentReplica.Id)

    local parentCooldownState = cooldowns[parentId]
    if not parentCooldownState then
        local scope = Fusion.scoped(Fusion, State)
        parentCooldownState = scope:Value({})

        cooldowns[parentId] = parentCooldownState
        Dependencies.Cooldowns:set(cooldowns)

        parentReplica.Maid:Add(function()
            scope:doCleanup()
            cooldowns[parentId] = nil
            Dependencies.Cooldowns:set(cooldowns)
        end)
    end

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, parentCooldownState, replica.Data.Name))
end)
