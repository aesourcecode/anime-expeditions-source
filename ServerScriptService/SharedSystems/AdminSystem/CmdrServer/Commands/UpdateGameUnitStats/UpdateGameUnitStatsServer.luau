local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, amount)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if gamePlayer then
        local gameUnits = gamePlayer.GameUnits

        for _, gameUnit in gameUnits do
            gameUnit:UpdateStats()
        end
        return "Unit stats successfully updated!"
    end
    return `Player {player.Name} is not in a game`
end
