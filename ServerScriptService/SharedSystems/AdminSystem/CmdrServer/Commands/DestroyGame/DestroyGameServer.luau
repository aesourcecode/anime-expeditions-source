local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return `Player {player.Name} is not in a game`
    end
    if currentGame:GetGamemode() == "Lobby" then
        return
    end

    currentGame:Destroy()
    return "Game successfully destroyed"
end
