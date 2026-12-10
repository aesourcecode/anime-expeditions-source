local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, increment)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if currentGame then
        for i = 1, increment do
            currentGame:IncrementWave(true)
        end
        return "Success"
    end
    return `Player {player.Name} is not in a game`
end
