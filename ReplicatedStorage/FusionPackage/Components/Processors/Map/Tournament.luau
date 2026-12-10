local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = {
    TournamentId: Fusion.UsedAs<string>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    local tournamentId = scope:KeyOf(props, "TournamentId")
    local tournamentStates = scope:TournamentProcessor({
        TournamentId = tournamentId
    })

    return Utils.merge(tournamentStates, {
        Rewards = {}
    })
end

export type State = typeof(processor())
return processor
