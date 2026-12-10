local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    playerClass:RemoveCounterTracker("VillainHunt")
    playerClass:ReconcileSet({ "EventData", "VillainHunt" }, {})

    return "success"
end
