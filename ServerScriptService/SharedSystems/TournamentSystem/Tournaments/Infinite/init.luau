local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local InfiniteTournament = require(script.InfiniteTournament)
local TournamentParams = require(script.Parameters)

local Infinite = {}

-- Create tournament for each map
function Infinite.new()
    for index, mapInfo in TournamentParams.Maps do
        local parameters = TableUtils.Merge(TournamentParams, mapInfo)
        local tournamentId = `Infinite_{index}`
        parameters = TableUtils.Merge(parameters, {
            Id = tournamentId,
            DisplayName = `Global Tournament #{index}`,
            LayoutOrder = 10 + index,
            MapIndex = index
        })

        Infinite.CreateTournamentModule(tournamentId)
        InfiniteTournament.new(parameters, tournamentId)
    end
end

function Infinite.CreateTournamentModule(tournamentId: string)
    local module = Instance.new("ModuleScript")
    module.Name = tournamentId
    module.Parent = script.Parent

    local parameters = script.Parameters:Clone()
    parameters.Parent = module
end

return Infinite
