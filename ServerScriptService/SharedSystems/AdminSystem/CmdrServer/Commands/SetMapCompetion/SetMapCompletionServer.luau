local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

local function setCompletion(playerClass, gameMap, gamemode, actName, difficulty, clearTime, maxWave)
    local queueData = {
        MapName = gameMap or "Any",
        Gamemode = gamemode or "Any",
        ActName = actName or "Any",
        Difficulty = difficulty or "Any"
    }
    local clearData = {
        Time = math.max(60 * 1, clearTime or 60 * 2),
        Wave = math.min(500, maxWave or 15)
    }
    playerClass:SaveMapCompletion(queueData, clearData)
end

return function(context, player, gameMap, gamemode, actName, difficulty, clearTime, maxWave)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    local maps = gameMap == "All" and Information.Maps:GetAllMaps() or { gameMap }
    local gamemodes = gamemode == "All" and Information.Maps:GetAllGamemodes() or { gamemode }
    local acts = actName == "All" and Information.Maps:GetAllActNames() or { actName }
    local difficulties = difficulty == "All" and { "Normal", "Hard" } or { difficulty }

    for _, mapName in maps do
        for _, gamemodeName in gamemodes do
            for _, act in acts do
                for _, gameDifficulty in difficulties do
                    setCompletion(playerClass, mapName, gamemodeName, act, gameDifficulty, clearTime, maxWave)
                end
            end
        end
    end
    return "success"
end
