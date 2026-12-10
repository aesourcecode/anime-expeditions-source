--[[
    In order to Subscribe a player to any Replica, ReplicaClient must
    be initialized on the client.

    REPLICA_SUBSCRIBE_PLAYER waits until the player is ready before
    subscribing the passed Replica.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
const PocketRiftUse = require("@game/ServerScriptService/GameSystems/RiftSystem/PocketRiftUse")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")

PlayerClass.configurePocketRift(PocketRiftUse.use)

Nodes.PLAYER_REPLICA_LOADED:IgnoreClient()
Nodes.PLAYER_REPLICA_LOADED:Connect(function(player: Player, replica: ReplicaServer.Replica)
    if PlayerClasses[player] ~= nil then
        return
    end -- exactly-once per player
    if player.Parent ~= Players then
        return
    end

    local playerClass = PlayerClass.new(player, replica)
    PlayerClasses[player] = playerClass
    playerClass:Initialize()
    Nodes.PLAYER_CLASS_LOADED:FireSelf(player, playerClass)
end)

-- Binds a callback to all current and future loaded players
Nodes.BIND_TO_PLAYER_CLASSES:IgnoreClient()
Nodes.BIND_TO_PLAYER_CLASSES:Connect(function(callback: (player: Player, playerClass: PlayerClass.Class) -> ())
    for player, playerClass in PlayerClasses do
        task.spawn(callback, player, playerClass)
    end
    return Nodes.PLAYER_CLASS_LOADED:Connect(callback)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    if PlayerClasses[player] then
        PlayerClasses[player]:Destroy()
        PlayerClasses[player] = nil
    end
end)
