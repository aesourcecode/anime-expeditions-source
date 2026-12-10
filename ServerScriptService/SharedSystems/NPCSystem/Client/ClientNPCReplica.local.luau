local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Cache = {} -- [replica] = true
ReplicaClient.OnNew("NPCData", function(replica: ReplicaClient.Replica)
    Cache[replica] = true
    replica.Maid:Add(function()
        Cache[replica] = nil
    end)
    Nodes.NPC_REPLICA_RECEIVED:FireSelf(replica)
end)

Nodes.NPC_GET_REPLICAS:Connect(function()
    return Cache
end)

task.defer(function()
    Nodes.NPC_REPLICAS_READY:FireSelf()
end)

return {}
