local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, amount)
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if gamePlayer then
        gamePlayer:SetYen(amount)
        return "Yen successfully set"
    end
    return `Player {player.Name} is not in a game`
end
