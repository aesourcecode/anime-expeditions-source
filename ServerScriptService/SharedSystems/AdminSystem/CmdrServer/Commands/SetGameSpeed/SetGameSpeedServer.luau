local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, speed)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return `Player {player.Name} is not in a game`
    end
    if not Information:IsTrusted(player) and currentGame:GetGamemode() == "Lobby" then
        return `Not allowed to set game speed in showcase zone`
    end
    if currentGame.TimeManager.Paused then
        return "Unable to change gamespeed because game is paused"
    end

    currentGame.TimeManager:SetSpeed(speed)
    print("------------------------------")
    print("USER SET GAME SPEED TO", speed)
    warn("USER SET GAME SPEED TO", speed)
    print("------------------------------")
    return "Game speed successfully changed"
end
