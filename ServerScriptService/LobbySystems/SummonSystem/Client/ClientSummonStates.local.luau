local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local activeReplicas = {}

ReplicaClient.OnNew("BannerData", function(replica: ReplicaClient.Replica)
    if not replica then
        return
    end

    local bannerId = replica.Data.BannerID
    Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.BannerData, bannerId)
    Nodes.CLIENT_BANNER_REPLICA_LOADED:FireSelf(bannerId, replica)
    activeReplicas[bannerId] = replica

    replica.Maid:Add(function()
        activeReplicas[bannerId] = nil
    end)
end)

Nodes.GET_ACTIVE_BANNERS:Connect(function()
    return activeReplicas
end)
