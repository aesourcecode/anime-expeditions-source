local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player, gameMap, gamemode, actName, difficulty)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    playerClass:Set({ "MapCompletion" }, {})
    return "success"
end
