local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, health)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if currentGame then
        currentGame:SetBaseHealth(health)
        return `Successfully set base health to {health}`
    end
    return `Player {player.Name} is not in a game`
end
