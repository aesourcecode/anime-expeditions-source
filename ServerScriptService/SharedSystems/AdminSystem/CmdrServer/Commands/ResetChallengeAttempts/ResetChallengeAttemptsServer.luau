local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player: Player, resetDailyHistory: boolean?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    playerClass:Set({ "ChallengeData", "ClearHistory" }, {})

    if resetDailyHistory then
        playerClass:Set({ "ChallengeData", "DailyClearHistory" }, {})
    end
    return "success"
end
