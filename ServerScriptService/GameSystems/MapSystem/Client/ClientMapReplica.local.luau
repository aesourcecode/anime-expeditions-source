local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local currentReplica: ReplicaClient.Replica
local mapReplicas = {}
local replicaArray = {}
local maid = Maid.new()

local function updateHookedState()
    local newReplica = replicaArray[1]

    if newReplica and newReplica ~= currentReplica then
        currentReplica = newReplica
        maid:DoCleaning()
        maid:GiveTask(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(newReplica, Dependencies.MapState))
    end
end

ReplicaClient.OnNew("MapData", function(replica: ReplicaClient.Replica)
    local mapId = replica.Data.MapID

    mapReplicas[mapId] = replica
    table.insert(replicaArray, replica)
    updateHookedState()

    local parametrs = replica.Data.Parameters or {}
    local oldMapName = parametrs.MapName

    replica:OnSet({ "Parameters" }, function(newParameters)
        local newParams = newParameters or {}
        if newParams.MapName == oldMapName then
            return
        end

        oldMapName = newParameters.MapName
        EnemyUtils:ClearMapCachedValues(mapId)
    end)

    replica.Maid:Add(function()
        EnemyUtils:ClearMapCachedValues(mapId)
    end)

    Nodes.SPECTATOR_CHANGED:FireSelf(replica.Data.Spectators)
    replica:OnChange(function(action, path, newValue, oldValue)
        if path[1] == "Spectators" then
            Nodes.SPECTATOR_CHANGED:FireSelf(replica.Data.Spectators)
        end
    end)

    replica.Maid:Add(Nodes.GET_GAME_SPECTATORS:Connect(function()
        return replica.Data.Spectators
    end))

    replica.Maid:Add(function()
        mapReplicas[mapId] = nil

        local index = table.find(replicaArray, replica)
        if index then
            table.remove(replicaArray, index)
            updateHookedState()
        end
    end)

    Nodes.MAP_REPLICA_READY:FireSelf(replica)
end)

Nodes.GET_ALL_MAP_REPLICAS:Connect(function()
    return mapReplicas
end)

Nodes.GET_MAP_REPLICA:Connect(function(mapId: string)
    return mapReplicas[mapId]
end)

Nodes.GET_MAP:Connect(function(mapId: string)
    local mapReplica = mapReplicas[mapId]
    if mapReplica then
        return mapReplica.Data.Map
    end
end)
