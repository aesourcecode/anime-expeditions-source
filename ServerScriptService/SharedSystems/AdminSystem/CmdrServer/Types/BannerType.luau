local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Nodes = require(ReplicatedStorage.Nodes)
local isServer = RunService:IsServer()

return function(registry)
    local activeBanners = Nodes.GET_ACTIVE_BANNERS:InvokeSelf()
    local list = TableUtils.Keys(activeBanners)
    local loadedNode = if isServer then Nodes.BANNER_LOADED else Nodes.CLIENT_BANNER_REPLICA_LOADED

    loadedNode:Connect(function(bannerId: string)
        if not table.find(list, bannerId) then
            table.insert(list, bannerId)
        end
    end)
    registry:RegisterType("banner", registry.Cmdr.Util.MakeEnumType("banner", list))
end
