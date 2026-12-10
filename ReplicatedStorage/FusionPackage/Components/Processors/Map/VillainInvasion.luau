local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map)
}

local function processor(scope: Fusion.Scope, queueData: Fusion.UsedAs<Types.QueueData?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local factions = scope:KeyOf(queueData, "Factions")
    local hasFactions = scope:IsFilled(factions)
    local _stageType = scope:KeyOf(queueData, "Type")

    local mapStates = scope:MapProcessor(queueData)

    return Utils.merge(mapStates, {
        Factions = factions,
        HasFactions = hasFactions
    })
end

export type State = typeof(processor())
return processor
