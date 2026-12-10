local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local rawGameParameters = scope:TKeyOf(Dependencies.GameState, { "Parameters" }, {})
    local gameParameters = scope:Value(peek(rawGameParameters))

    local mapStates = scope:QueueDataProcessor(gameParameters)

    local function updateGameParameters()
        local newParameters = peek(rawGameParameters) or {}
        local currentParameters = peek(gameParameters) or {}
        if not Utils.isDeepEqual(newParameters, currentParameters) then
            gameParameters:set(newParameters)
        end
    end
    scope:Observer(rawGameParameters):onBind(function()
        Utils.debounceCall(1, true, updateGameParameters)
    end)

    return Utils.merge(mapStates, {
        Paths = scope:Fallback(scope:KeyOf(Dependencies.MapState, "Paths"), {}),
        DisabledPaths = scope:Fallback(scope:KeyOf(Dependencies.MapState, "DisabledPaths"), {}),
        MapID = scope:KeyOf(Dependencies.MapState, "MapID"),
        Parameters = gameParameters
    })
end

export type State = typeof(processor())
return processor
