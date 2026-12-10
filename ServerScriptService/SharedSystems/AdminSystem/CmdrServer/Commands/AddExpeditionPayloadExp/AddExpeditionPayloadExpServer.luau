local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, toAdd: number)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    currentGame.MapClass:AddExp(toAdd)
    return "Success"
end
