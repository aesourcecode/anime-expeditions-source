local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State

local function processor(scope: Fusion.Scope, unitStates: UnitStates, previousStatStates: UnitStates?)
    local scope = innerScope(scope, Fusion)

    return scope:Computed(function(use)
        local farm = use(unitStates.Farm) or 0
        local isFarm = farm > 0
        local stat = if isFarm then farm else use(unitStates.DPS) or 0
        local cost = use(unitStates.Cost) or 0

        if previousStatStates and (use(unitStates.Upgrade) or 0) > 0 then
            local previousStat = if isFarm then use(previousStatStates.Farm) or 0 else use(previousStatStates.DPS) or 0
            stat -= previousStat
        end

        return stat / math.max(cost, 1) * 100
    end)
end

export type State = typeof(processor())
return processor
