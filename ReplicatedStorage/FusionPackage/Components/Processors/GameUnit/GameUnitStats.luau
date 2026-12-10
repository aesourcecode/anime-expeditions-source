local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
}

type Properties = {
    Data: Fusion.UsedAs<{}>,
    UnitData: Fusion.UsedAs<Types.UnitData>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- ShownSkill only exists while a kit's attacks use another skill than its stats'
    -- (Unit.SetShownSkill): that skill's name, duration, ticks and hitbox are shown
    -- instead, now and after an upgrade
    local shownSkill = scope:KeyOf(props.Data, "ShownSkill")
    local shownSkillName = scope:KeyOf(shownSkill, "SkillName")

    local unitData = scope:Fallback(props.UnitData, scope:Freeze(scope:KeyOf(props.Data, "UnitData")))
    local unitStats = scope:UnitStatsProcessor({
        Asset = scope:KeyOf(unitData, "Asset"),
        Data = unitData,
        Upgrade = scope:KeyOf(props.Data, "Upgrade"),
        SkillName = scope:Fallback(shownSkillName, scope:KeyOf(props.Data, "CurrentStats", "SkillName"))
    })
    local nextUnitStats = scope:UnitStatsProcessor({
        Asset = scope:KeyOf(unitData, "Asset"),
        Data = unitData,
        Upgrade = scope:KeyOf(props.Data, "Upgrade"),
        SkillName = scope:Fallback(shownSkillName, scope:KeyOf(props.Data, "NextStats", "SkillName")),
        UpgradeOffset = 1
    })

    -- ShownStats / ShownNextStats only exist while the unit has display-only buffs: its
    -- stats as if those applied, so each value matches the buff multiplier shown next to
    -- it
    local rawStats = scope:Freeze(scope:KeyOf(props.Data, "CurrentStats"))
    local calculatedStats =
        scope:Freeze(scope:Fallback(scope:KeyOf(props.Data, "ShownStats"), scope:KeyOf(props.Data, "CurrentStats")))
    local nextStats =
        scope:Freeze(scope:Fallback(scope:KeyOf(props.Data, "ShownNextStats"), scope:KeyOf(props.Data, "NextStats")))

    local currentAttackSpeed = scope:KeyOf(calculatedStats, "AttackSpeed")
    local nextAttackSpeed = scope:KeyOf(nextStats, "AttackSpeed")

    local function getLiveSkillDuration(statsProcessor, liveAttackSpeed)
        return scope:Computed(function(use, scope: typeof(scope))
            local baseDuration = use(statsProcessor.BaseSkillDuration) or 0
            local attackSpeed = use(liveAttackSpeed)
            if typeof(attackSpeed) ~= "number" or attackSpeed <= 0 then
                attackSpeed = use(statsProcessor.AttackSpeed) or 1
            end
            return baseDuration / math.max(attackSpeed, 0.01)
        end)
    end

    local currentStats = Utils.merge(table.clone(unitStats), {
        SkillDuration = getLiveSkillDuration(unitStats, currentAttackSpeed),
        Damage = scope:Fallback(scope:KeyOf(calculatedStats, "Damage"), unitStats.Damage),
        SPA = scope:Fallback(scope:KeyOf(calculatedStats, "SPA"), unitStats.SPA),
        Range = scope:Fallback(scope:KeyOf(calculatedStats, "Range"), unitStats.Range),
        CritChance = scope:Fallback(scope:KeyOf(calculatedStats, "CritChance"), unitStats.CritChance),
        CritDamage = scope:Fallback(scope:KeyOf(calculatedStats, "CritDamage"), unitStats.CritDamage),
        HasCritStats = nil,

        Cost = scope:Fallback(scope:KeyOf(calculatedStats, "Cost"), unitStats.Cost),
        Farm = scope:Fallback(scope:KeyOf(calculatedStats, "Farm"), unitStats.Farm),

        HitboxType = scope:Fallback(
            scope:KeyOf(shownSkill, "HitboxType"),
            scope:Fallback(scope:KeyOf(calculatedStats, "HitboxType"), unitStats.HitboxType)
        ),
        HitboxSize = scope:Fallback(
            scope:KeyOf(shownSkill, "HitboxSize"),
            scope:Fallback(scope:KeyOf(calculatedStats, "HitboxSize"), unitStats.HitboxSize)
        ),
        SkillName = scope:Fallback(
            shownSkillName,
            scope:Fallback(scope:KeyOf(calculatedStats, "SkillName"), unitStats.SkillName)
        ),
        SkillDisplayName = scope:Fallback(
            unitStats.SkillInfoDisplayName,
            scope:Fallback(scope:KeyOf(calculatedStats, "DisplayName"), unitStats.SkillDisplayName)
        )
    })
    currentStats.HasCritStats = scope:Computed(function(use, scope: typeof(scope))
        local critChance = use(currentStats.CritChance) or 0
        local critDamage = use(currentStats.CritDamage) or 50
        return critChance ~= 0 or critDamage ~= 50
    end)
    -- A steady rate, so it leaves out display-only buffs (a bonus on one attack)
    local rawDamage = scope:Fallback(scope:KeyOf(rawStats, "Damage"), unitStats.Damage)
    currentStats.DPS = scope:Computed(function(use, scope: typeof(scope))
        local damage = use(rawDamage) or 0
        local range = use(currentStats.Range) or 0
        local spa = use(currentStats.SPA) or 1

        local critChance = (use(currentStats.CritChance) or 0) / 100
        local critDamage = (use(currentStats.CritDamage) or 50) / 100

        local average = damage * (1 - critChance) + (damage * (1 + critDamage)) * critChance
        local rangeMultiplier = 1 --math.sqrt(range)
        return (average * rangeMultiplier) / spa
    end)

    local nextStats = Utils.merge(unitStats, {
        HasUpgrade = nextUnitStats.HasUpgrade,
        SkillDuration = getLiveSkillDuration(nextUnitStats, nextAttackSpeed),
        SkillTicks = nextUnitStats.SkillTicks,
        Damage = scope:Fallback(scope:KeyOf(nextStats, "Damage"), nextUnitStats.Damage),
        SPA = scope:Fallback(scope:KeyOf(nextStats, "SPA"), nextUnitStats.SPA),
        Range = scope:Fallback(scope:KeyOf(nextStats, "Range"), nextUnitStats.Range),
        CritChance = scope:Fallback(scope:KeyOf(nextStats, "CritChance"), nextUnitStats.CritChance),
        CritDamage = scope:Fallback(scope:KeyOf(nextStats, "CritDamage"), nextUnitStats.CritDamage),
        HasCritStats = nil,

        Cost = scope:Fallback(scope:KeyOf(nextStats, "Cost"), nextUnitStats.Cost),
        Farm = scope:Fallback(scope:KeyOf(nextStats, "Farm"), nextUnitStats.Farm),

        HitboxType = scope:Fallback(
            scope:KeyOf(shownSkill, "HitboxType"),
            scope:Fallback(scope:KeyOf(nextStats, "HitboxType"), nextUnitStats.HitboxType)
        ),
        HitboxSize = scope:Fallback(
            scope:KeyOf(shownSkill, "HitboxSize"),
            scope:Fallback(scope:KeyOf(nextStats, "HitboxSize"), nextUnitStats.HitboxSize)
        ),
        SkillName = scope:Fallback(
            shownSkillName,
            scope:Fallback(scope:KeyOf(nextStats, "SkillName"), nextUnitStats.SkillName)
        ),
        SkillDisplayName = scope:Fallback(
            nextUnitStats.SkillInfoDisplayName,
            scope:Fallback(scope:KeyOf(nextStats, "DisplayName"), nextUnitStats.SkillDisplayName)
        ),
        HasNewSkill = nil
    })
    nextStats.HasCritStats = scope:Computed(function(use, scope: typeof(scope))
        local critChance = use(nextStats.CritChance) or 0
        local critDamage = use(nextStats.CritDamage) or 50
        return critChance ~= 0 or critDamage ~= 50
    end)
    nextStats.HasNewSkill = scope:Computed(function(use, scope: typeof(scope))
        local nextSkill = use(nextStats.SkillName)
        return nextSkill and use(currentStats.SkillName) ~= nextSkill
    end)

    return Utils.merge(currentStats, {
        BuffStatDeltas = scope:KeyOf(props.Data, "BuffStatDeltas"),
        Current = currentStats,
        Next = nextStats
    })
end

export type State = typeof(processor())
return processor
