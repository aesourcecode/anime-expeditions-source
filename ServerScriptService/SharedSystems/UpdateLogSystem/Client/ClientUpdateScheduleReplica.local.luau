local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

ReplicaClient.OnNew("UpdateSchedule", function(replica: ReplicaClient.Replica)
    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.UpdateSchedule))
end)
