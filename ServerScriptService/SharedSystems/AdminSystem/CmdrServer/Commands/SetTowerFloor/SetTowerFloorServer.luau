local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, floor: number)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    local parameters = currentGame and currentGame:GetParameters()
    if not parameters or parameters.TournamentId ~= "TowerOfGod" then
        return "Only usable in Tower!"
    end

    currentGame:SetFloor(floor)
    return "Success"
end
