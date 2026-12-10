local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local Gates = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Rift.StarrkRift.Gates)

return function(context, pathIndex: number)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Rift" then
        return "Only usable in a rift"
    end
    if not currentGame.Gates then
        return "This rift has no gates"
    end
    if not Gates.Open(currentGame, pathIndex) then
        return `No path {pathIndex}`
    end
    return `Gate opened on path {pathIndex}`
end
