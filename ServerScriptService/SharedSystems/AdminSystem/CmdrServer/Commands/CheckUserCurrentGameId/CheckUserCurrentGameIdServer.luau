local ServerStorage = game:GetService("ServerStorage")

return function(_context, player: Player)
    local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return `No PlayerClass for {player.Name}`
    end

    local currentGameId = playerClass.CurrentGameId
    local lines = {
        `--- CurrentGameId for {player.Name} ({player.UserId}) ---`,
        `CurrentGameId: {currentGameId}`,
        `IsInGame: {playerClass:IsInGame()}`,
        "---"
    }

    return table.concat(lines, "\n")
end
