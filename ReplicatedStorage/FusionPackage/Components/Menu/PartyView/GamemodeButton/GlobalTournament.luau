local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    TournamentId: Fusion.UsedAs<string>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local globalTournaments = scope:Computed(function(use, scope: typeof(scope))
        local tournaments = use(Dependencies.TournamentData)
        local output = {}

        for tournamentId, tournamentData in tournaments do
            local tournamentData = use(tournamentData)
            if not tournamentData then
                continue
            end

            if tournamentData.MaxBrackets == 1 and tournamentData.IsGlobalTournament then
                table.insert(output, tournamentId)
            end
        end
        return output
    end)
    local tournamentCount = scope:Length(globalTournaments)
    local tournamentStates = scope:TournamentProcessor({
        TournamentId = scope:KeyOf(globalTournaments, 1)
    })

    return {
        Header = scope:Output(string.format, "%i Tournaments Active", tournamentCount),

        Title = scope:Output(string.format, "Season %s", tournamentStates.DisplaySeason),

        Subtitle = scope:Computed(function(use, scope: typeof(scope))
            local seconds = use(tournamentStates.TimeLeft) or 0
            if seconds <= 0 then
                return `Season ended`
            end

            local formattedTime = Utils.formatTime(seconds, 2, "Short")
            return `Season ends in {Utils.weight(formattedTime, "ExtraBold")}`
        end),

        PreviewImage = tournamentStates.PreviewImage
    }
end
