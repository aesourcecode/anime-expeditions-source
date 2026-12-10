local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local replicas = {}

ReplicaClient.OnNew("GuildData", function(replica: ReplicaClient.Replica)
    if Dependencies.Information.GuildDisabled then
        return
    end
    local guildId = replica.Tags.GuildId
    if not guildId then
        return
    end

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.GuildData))
end)

ReplicaClient.OnNew("GuildInvites", function(replica: ReplicaClient.Replica)
    if Dependencies.Information.GuildDisabled then
        return
    end
    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.GuildInvites))
end)
