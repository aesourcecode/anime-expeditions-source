local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local Tournament = {}

local Tournaments = {}
for _, module in script:GetChildren() do
    Tournaments[module.Name] = require(module)
end

function Tournament.new(params: GameClass.Parameters?)
    local tournamentId = params.TournamentId

    local tournament = TournamentClass.Get(tournamentId)
    local gamemode = tournament and tournament.Parameters.Gamemode or tournamentId

    if Tournaments[gamemode] then
        return Tournaments[gamemode].new(params)
    else
        return Tournaments.BaseTournament.new(params)
    end
end

return Tournament
