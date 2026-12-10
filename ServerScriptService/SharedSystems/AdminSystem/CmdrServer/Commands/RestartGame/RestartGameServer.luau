local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, request: boolean)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return `Player {player.Name} is not in a game`
    end

    if request then
        currentGame:Request_Restart()
    else
        currentGame:Restart()
    end

    return "Success"
end
