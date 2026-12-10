local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local replicas = {}

ReplicaClient.OnNew("ShopData", function(replica: ReplicaClient.Replica)
    local dataKey = replica.Data.DataKey
    replicas[dataKey] = replica

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.ShopData, dataKey))
    replica.Maid:Add(function()
        replicas[dataKey] = nil
    end)
end)

Nodes.GET_SHOP_REPLICA:Connect(function(dataKey: string)
    return replicas[dataKey]
end)

Nodes.BIND_TO_SHOP_REPLICA:Connect(function(dataKey: string, callback: (replica: ReplicaClient.Replica) -> ())
    return task.spawn(function()
        if not replicas[dataKey] then
            repeat
                task.wait(0.5)
            until replicas[dataKey]
        end
        callback(replicas[dataKey])
    end)
end)
