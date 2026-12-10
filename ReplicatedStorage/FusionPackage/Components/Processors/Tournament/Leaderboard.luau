local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local LeaderboardProcessor = require(Package.Components.Processors.Leaderboard)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    LeaderboardProcessor = require(Package.Components.Processors.Leaderboard)
}

type Properties = LeaderboardProcessor.Properties & {
    TournamentStates: TournamentProcessor.State?,
    Season: Fusion.UsedAs<number>?,
    Bracket: Fusion.UsedAs<number>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local tournamentStates: TournamentProcessor.State = props.TournamentStates

    return scope:LeaderboardProcessor(Utils.merge(
        props,
        {
            FetchLeaderboard = function(use, scope: typeof(scope), token)
                local tournamentId = use(tournamentStates.ID)
                local season = use(props.Season)
                local bracket = use(props.Bracket)

                if tournamentId and season and bracket then
                    local result = Actions.GetTournamentLeaderboardData(tournamentId, season, bracket)
                    if not token.cancelled then
                        return result
                    end
                end
            end,
            LocalKey = tournamentStates.TeamKey
        } :: LeaderboardProcessor.Properties
    ))
end

export type State = typeof(processor())
return processor
