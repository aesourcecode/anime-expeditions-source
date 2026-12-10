local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

return function(context, player, tournamentId, bracketName)
    local bracketNum = Information.Tournaments:GetBracketNumberFromDisplayName(bracketName)
    if not bracketNum then
        return "bracket not found"
    end

    local tournament = TournamentClass.Get(tournamentId)
    if not tournament then
        return "tournament not found!"
    end

    local playerClass = PlayerClasses[player]
    local season = tournament.Parameters:GetCurrentSeason()
    playerClass.Replica:Set(
        { "TournamentData", "ActiveBrackets", tournamentId, tostring(season), "BracketName" },
        tostring(bracketNum)
    )

    return "success"
end
