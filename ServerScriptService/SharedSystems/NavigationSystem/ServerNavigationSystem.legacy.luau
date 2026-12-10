local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local navigatingPlayers = {}

local function setPlayerNavigation(player: Player, target: any, endCallback: ((reached: boolean) -> ())?)
    local previousCallback = navigatingPlayers[player]
    if previousCallback then
        navigatingPlayers[player] = nil
        previousCallback(false)
    end

    Nodes.NAVIGATION_START:FireClient(player, target)
    endCallback = endCallback or function() end
    navigatingPlayers[player] = endCallback or function() end

    return function()
        if navigatingPlayers[player] == endCallback then
            Nodes.NAVIGATION_END:FireClient(player)
            navigatingPlayers[player] = nil
            endCallback(false)
        end
    end
end

local function endPlayerNavigation(player: Player)
    local endCallback = navigatingPlayers[player]
    if endCallback then
        Nodes.NAVIGATION_END:FireClient(player)
        navigatingPlayers[player] = nil
        endCallback(false)
    end
end

local function onPlayerNavigationReached(player: Player)
    local endCallback = navigatingPlayers[player]
    if endCallback then
        navigatingPlayers[player] = nil
        endCallback(true)
    end
end

Players.PlayerRemoving:Connect(endPlayerNavigation)

-- Clear current navigation when player enters or leaves any game
Nodes.BIND_TO_PLAYER_CLASSES:FireSelf(function(player: Player, playerClass: PlayerClasses.Class)
    playerClass.GameJoined:Connect(function()
        endPlayerNavigation(player)
    end)
    playerClass.GameLeft:Connect(function()
        endPlayerNavigation(player)
    end)
end)

-- Server
Nodes.SET_PLAYER_NAVIGATION:IgnoreClient()
Nodes.SET_PLAYER_NAVIGATION:Connect(setPlayerNavigation)

Nodes.CLEAR_PLAYER_NAVIGATION:IgnoreClient()
Nodes.CLEAR_PLAYER_NAVIGATION:Connect(endPlayerNavigation)

-- Client
Nodes.PLAYER_NAVIGATION_TARGET_REACHED:Connect(onPlayerNavigationReached)
