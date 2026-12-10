local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, amount: number?)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if currentGame then
        for i = 1, (amount or 1) do
            currentGame:End(true)
        end
        return "Game successfully won"
    end
    return `Player {player.Name} is not in a game`
end
