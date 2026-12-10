local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local mountReplica
local isParticipant = false

ReplicaClient.OnNew("MountData", function(replica: ReplicaClient.Replica)
    if replica.Tags.Player ~= Players.LocalPlayer then
        return
    end

    mountReplica = replica

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.ActiveMountData))
end)

Nodes.MOUNT_PARTICIPANT_ADDED:Connect(function(driverPlayer: Player, participant: Player)
    if participant ~= Players.LocalPlayer then
        return
    end
    isParticipant = true
end)

Nodes.MOUNT_PARTICIPANT_REMOVED:Connect(function(driverPlayer: Player, participant: Player)
    if participant ~= Players.LocalPlayer then
        return
    end
    isParticipant = false
end)

Nodes.IS_RIDING_MOUNT:Connect(function()
    if isParticipant then
        return true
    end
    if not mountReplica then
        return false
    end
    return mountReplica.Data.RidingMountId ~= nil
end)
