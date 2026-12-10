local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    playerClass:ReconcileSet({ "EventData", "BossBountyEvent" }, {})

    return "Cleared Boss Bounty for " .. player.Name
end
