local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local replicas = {}

ReplicaClient.OnNew("BattlepassData", function(replica: ReplicaClient.Replica)
    local dataKey = replica.Data.DataKey

    replicas[dataKey] = replica

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.BattlepassData, dataKey))
    replica.Maid:Add(function()
        replicas[dataKey] = nil
    end)
end)
