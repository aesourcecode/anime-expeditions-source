local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Nodes = require(ReplicatedStorage.Nodes)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)
local Utils = require(ReplicatedStorage.Shared.Utils)

return function(context, userId, tournamentId)
    local tournament = TournamentClass.Get(tournamentId)
    if not tournament then
        return "tournament not found!"
    end

    local profileView = Nodes.GET_PLAYER_PROFILE:InvokeSelf(userId)
    if not profileView or not profileView.Data then
        return "could not load profile for that user"
    end

    local season = tournament.Parameters:GetCurrentSeason()
    local seasonKey = tostring(season)
    local tournamentData = profileView.Data.TournamentData

    local active = tournamentData and tournamentData.ActiveBrackets and tournamentData.ActiveBrackets[tournamentId]
    local activeEntry = active and active[seasonKey]

    local history = tournamentData and tournamentData.History and tournamentData.History[tournamentId]
    local historyEntry = history and history[seasonKey]

    local bracketData = (activeEntry and activeEntry.TeamKey and activeEntry) or historyEntry or activeEntry
    if not bracketData then
        return "player has no tournament data this season"
    end

    local teamKey = bracketData.TeamKey
    local bracketName = bracketData.BracketName
    if not teamKey or not bracketName then
        return "player is not in a finalized team"
    end

    Nodes.SEND_DATA_MESSAGE:InvokeSelf(tostring(userId), {
        Type = "SetPlayerData",
        Paths = {
            { { "TournamentData", "ActiveBrackets", tournamentId, seasonKey, "HighestScore" }, 0 }
        }
    })

    local datastore = tournament.Datastore:GetDataStore(season, bracketName)
    local ordered = tournament.Datastore:GetOrderedDataStore(season, bracketName)
    local globalOrdered = tournament.Datastore:GetOrderedDataStore(season, "_GLOBAL")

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
