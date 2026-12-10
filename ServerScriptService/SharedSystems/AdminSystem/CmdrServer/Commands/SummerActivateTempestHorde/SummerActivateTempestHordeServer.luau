local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return "Not in a game."
    end

    if not currentGame.ActivateTempestHorde then
        return "Not in a Summer Fishing game."
    end

    local success, reason = currentGame:ActivateTempestHorde(player, true)
    if not success then
        return reason or "Failed to activate Tempest Horde."
    end

    return "Tempest Horde activated."
end
