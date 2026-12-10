local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)
local Maps = Information.Maps

return function(context, players, gamemode, mapName, actNum, difficulty, tournamentId)
    local mapInfo = Maps:GetMapData(gamemode, mapName)
    if not mapInfo then
        return "Invalid map"
    end

    local actProgression = mapInfo.ActProgression
    local actName = actProgression and actProgression[actNum]
    if actProgression and not actName then
        return `Map {mapName} only has acts {table.concat(actProgression, ", ")}!`
    end

    if not Information:IsTrusted(context.Executor) and not Information:IsWikiTrusted(context.Executor) then
        local gamemodeInfo = Information.Gamemodes[gamemode] or {}
        local gamemodeUpdate = gamemodeInfo.Update or Information.Update
        if gamemodeUpdate > Information.Update then
            return
        end
    end

    Nodes.START_GAME:FireSelf({
        AdminStart = true,
        Players = players,
        QueueData = {
            Gamemode = gamemode,
            MapName = mapName,
            ActName = actName,
            Difficulty = difficulty or "Normal",
            HostUserId = players[1].UserId,
            TournamentId = tournamentId
        }
    })
    return
end
