--[[
    In order to Subscribe a player to any Replica, ReplicaClient must
    be initialized on the client.

    REPLICA_SUBSCRIBE_PLAYER waits until the player is ready before
    subscribing the passed Replica.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Remote = require("@packages/ReplicaShared").getRemote()
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")

local readyPlayers = {}
local loadedPlayers = {}

local function markPlayerReady(player: Player, source: string): boolean
    if not readyPlayers[player] then
        readyPlayers[player] = true
        Nodes.REPLICA_SUBSCRIBE_READY_SERVER:Fire(player, true)
        return true
    end
    return false
end

local ReadyFallbackRemote = Remote.New("ReplicaSubscribeReadyFallback")
ReadyFallbackRemote.OnServerEvent:Connect(function(player: Player)
    markPlayerReady(player, "FALLBACK remote")
end)

Nodes.REPLICA_SUBSCRIBE_PLAYER:IgnoreClient()
Nodes.REPLICA_SUBSCRIBE_PLAYER:Connect(function(player: Player, replica: ReplicaServer.Replica)
    local _waitStart = os.clock()
    while not readyPlayers[player] do
        if player.Parent ~= Players then
            return false
        end
        task.wait(0.1)
    end

    replica:Subscribe(player)
    return true
end)

Nodes.REPLICA_SUBSCRIBE_READY_SERVER:IgnoreClient()
Nodes.REPLICA_SUBSCRIBE_READY:HandleRequest(function(player: Player)
    return markPlayerReady(player, "Nodes request") or nil
end)

Nodes.REPLICA_IS_REPLICATION_READY:IgnoreClient()
Nodes.REPLICA_IS_REPLICATION_READY:Connect(function(player)
    return readyPlayers[player]
end)

Nodes.CLIENT_PLAYER_REPLICA_RECEIVED:Connect(function(player: Player)
    if not loadedPlayers[player] then
        loadedPlayers[player] = true
        Nodes.PLAYER_REPLICA_RECEIVED:FireSelf(player)
        return true
    end
end)

Players.PlayerRemoving:Connect(function(player: Player)
    readyPlayers[player] = nil
    loadedPlayers[player] = nil
end)
