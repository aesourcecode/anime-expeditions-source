local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = {
    TournamentId: Fusion.UsedAs<string>,
    Season: Fusion.UsedAs<number>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, tournamentStates: TournamentProcessor.State)
    local scope = innerScope(scope, Fusion, State, Components)

    local placement = scope:Value(nil)
    local placementThread: thread? = nil

    local function updatePlacement()
        if placementThread then
            task.cancel(placementThread)
            placementThread = nil
        end

        placement:set(nil)
        placementThread = task.defer(function()
            local tournamentId = peek(tournamentStates.ID) or "Solo"
            local success, result = pcall(function()
                return Actions.GetTournamentPlacement(tournamentId)
            end)

            if success then
                placement:set(result)
            else
                warn("[TournamentProcessor] Failed to get placement for", tournamentId, ":", result)
            end

            placementThread = nil
        end)
    end

    scope:Observer(tournamentStates.ID):onBind(updatePlacement)
    scope:Observer(tournamentStates.HasScore):onChange(function()
        if peek(tournamentStates.HasScore) == true and peek(placement) == nil then
            updatePlacement()
        end
    end)
    table.insert(scope, function()
        if placementThread then
            task.cancel(placementThread)
            placementThread = nil
        end
    end)

    return placement
end

export type State = typeof(processor())
return processor
