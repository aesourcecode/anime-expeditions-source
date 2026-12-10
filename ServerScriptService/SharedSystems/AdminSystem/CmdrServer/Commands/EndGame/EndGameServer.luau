local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if currentGame then
        currentGame:End(false)
        return "Game successfully ended"
    end
    return `Player {player.Name} is not in a game`
end
