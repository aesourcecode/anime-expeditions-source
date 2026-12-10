local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {}

type Properties = UnitStatsProcessor.Properties & {
    Stat: Fusion.UsedAs<string?>
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local unitData = scope:Freeze(scope:Fallback(props.Data, scope:KeyOf(Dependencies.UnitData, props.ID or "")))
    local unitName = scope:Fallback(props.Asset, scope:KeyOf(unitData, "Asset"))
    local upgradeInfo = scope:KeyOf(Dependencies.Assets, unitName, "UpgradeInfo")
    local maxUpgrade = scope:Length(upgradeInfo)

    local unclampedUpgrade = scope:Computed(function(use, scope: typeof(scope))
        local upgradeOffset = use(props.UpgradeOffset) or 0
        local upgrade = use(props.Upgrade) or 0
        local maxUpgrade = use(maxUpgrade) or 0
        return upgrade + upgradeOffset
    end)
    local upgrade = scope:Output(math.clamp, unclampedUpgrade, 0, maxUpgrade)
    local baseStat = scope:KeyOf(upgradeInfo, upgrade, props.Stat)

    local level = scope:KeyOf(unitData, "Level")
    local trait = scope:KeyOf(unitData, "Trait")
    local ascension = scope:KeyOf(unitData, "Ascension")
    local equipment = scope:Freeze(scope:KeyOf(unitData, "Equipment"))
    local statPotential = scope:Freeze(scope:KeyOf(unitData, "StatPotential"))
    local buffs = props.Buffs

    local statParameters = scope:Computed(function(use, scope: typeof(scope))
        local gameModifiers = use(Dependencies.GameModifiers)
        local statPotential = use(statPotential)
        local equipment = use(equipment)
        local ascension = use(ascension)
        local level = use(level)
        local trait = use(trait)
        local buffs = use(buffs)

        return {
            Level = level,
            Trait = trait,
            Equipment = equipment,
            StatPotential = statPotential,
            Buffs = buffs,
            Ascension = ascension,
            GameModifiers = gameModifiers
        }
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local statName = use(props.Stat)
        local baseStat = use(baseStat) or 0
        local statParameters = use(statParameters)
        return Actions.GetCalculatedStatFromData(statName, baseStat, statParameters)
    end)
end

export type State = typeof(processor())
return processor
