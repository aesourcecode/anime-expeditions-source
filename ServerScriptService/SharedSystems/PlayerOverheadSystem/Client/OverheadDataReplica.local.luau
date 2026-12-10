local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local replicas = {}

ReplicaClient.OnNew("PlayerOverheadData", function(replica: ReplicaClient.Replica)
    local player = replica.Tags.Player
    if not player then
        return
    end

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.PlayerOverheadData, player))
end)
