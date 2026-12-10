local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatProcessor = require(Package.Components.Processors.Asset.UnitStat)
local Components = {
    UnitStatProcessor = UnitStatProcessor
}

type Properties = {
    UnitStates: UnitProcessor.State,
    [any]: any
}

local function processor(scope: Fusion.Scope, unitStates: UnitProcessor.State)
    local scope = innerScope(scope, Fusion, State, Components)

    local upgradeTable = scope:Computed(function(use, scope: typeof(scope))
        local maxUpgrade = use(unitStates.MaxUpgrade) or 0
        local upgrade = use(unitStates.Upgrade) or maxUpgrade
        local output = {}

        for upgrade = 0, math.min(upgrade, maxUpgrade) do
            table.insert(output, upgrade)
        end
        return output
    end)
    local upgradeCosts = scope:ForValues(upgradeTable, function(use, scope: typeof(scope), upgrade: number)
        return scope:UnitStatProcessor({
            Stat = "Cost",
            Asset = unitStates.Asset,
            Data = unitStates.Data,
            Upgrade = upgrade
        })
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local upgrade = use(unitStates.Upgrade) or 0
        local upgradeCosts = use(upgradeCosts) or {}
        local output = 0

        for index = 0, upgrade + 1 do
            local upgradeCost: UnitStatProcessor.State = use(upgradeCosts[index]) or 0
            output += upgradeCost
        end
        return output
    end)
end

export type State = typeof(processor())
return processor
