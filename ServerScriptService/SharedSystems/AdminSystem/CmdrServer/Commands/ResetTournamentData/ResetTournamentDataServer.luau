local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)
local Utils = require(ReplicatedStorage.Shared.Utils)

return function(context, userId, tournamentId)
    local tournament = TournamentClass.Get(tournamentId)
    if not tournament then
        return "tournament not found!"
    end
    if not userId then
        return "userId not found"
    end

    local season = tournament.Parameters:GetCurrentSeason()
    local player = game.Players:GetPlayerByUserId(userId)
    local bracketName, teamKey
    if player then
        local playerClass = PlayerClasses[player]
        local bracketData = tournament.Parameters:GetPlayerTournamentData(player, season)
        bracketName, teamKey = bracketData and bracketData.BracketName, bracketData and bracketData.TeamKey
        playerClass:Set({ "TournamentData", "ActiveBrackets", tournamentId, tostring(season) }, nil)
    else
        Nodes.SEND_DATA_MESSAGE:FireSelf(tostring(userId), {
            Type = "SetPlayerData",
            Paths = {
                { { "TournamentData", "ActiveBrackets", tournamentId, tostring(season) }, nil }
            }
        })
        local profileData = Nodes.GET_PLAYER_PROFILE:InvokeSelf(userId)
        if profileData and profileData.Data then
            local bracketData = profileData.Data.TournamentData.ActiveBrackets[tournamentId]
            bracketName, teamKey = bracketData and bracketData.BracketName, bracketData and bracketData.TeamKey
        end
    end

    if not bracketName or not teamKey then
        return `Data was reset, but bracketName or teamKey not found - Bracket: {bracketName} | TeamKey: {teamKey}`
    end

    local datastore = tournament.Datastore:GetDataStore(season, bracketName)
    local ordered = tournament.Datastore:GetOrderedDataStore(season, bracketName)
    local globalOrdered = tournament.Datastore:GetOrderedDataStore(season, "_GLOBAL")

    -- Update regular datastore
    Utils:RetryDatastoreRequest(function()
        datastore:UpdateAsync(teamKey, function(old)
            if not old then
                return nil
            end
            old.HighestScore = 0
            return old
        end)
    end, {
        RequestType = Enum.DataStoreRequestType.SetIncrementAsync
    })

    -- Remove from ordered datastores
    Utils:RetryDatastoreRequest(function()
        ordered:RemoveAsync(teamKey)
    end, {
        RequestType = Enum.DataStoreRequestType.UpdateAsync
    })

    Utils:RetryDatastoreRequest(function()
        globalOrdered:RemoveAsync(teamKey)
    end, {
        RequestType = Enum.DataStoreRequestType.UpdateAsync
    })

    return "success"
end
