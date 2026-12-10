local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local TournamentMenu = require(Package.Components.Menu.Tournament)
local Components = {
    TournamentMenu = require(Package.Components.Menu.Tournament)
}
type Properties = TournamentMenu.Properties & {
    [any]: any
}
local DefaultProperties: Properties = {
    Tournaments = { "Infinite" },
    Title = "Global Tournaments"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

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

        table.sort(output, function(a, b)
            local dataA, dataB = use(tournaments[a]), use(tournaments[b])
            local infoA, infoB = dataA.Info or {}, dataB.Info or {}
            local orderA = infoA.LayoutOrder or 0
            local orderB = infoB.LayoutOrder or 0
            if orderA ~= orderB then
                return orderA < orderB
            end
            return a < b
        end)

        return output
    end)
    return scope:TournamentMenu(Utils.merge(props, {
        Tournaments = globalTournaments
    }))
end
