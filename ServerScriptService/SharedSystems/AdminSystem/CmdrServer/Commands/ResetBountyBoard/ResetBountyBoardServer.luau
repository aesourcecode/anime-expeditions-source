local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    Nodes.QUEST_RESET_CATEGORY:FireSelf(player, "BountyBoard", true)

    return "success"
end
