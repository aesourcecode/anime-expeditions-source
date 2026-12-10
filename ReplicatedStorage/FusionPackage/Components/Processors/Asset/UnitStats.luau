local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

export type Properties = {
    Asset: Fusion.UsedAs<string?>,
    ID: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>?,
    Cost: Fusion.UsedAs<number>?,
    Buffs: Fusion.UsedAs<{}>?,

    Upgrade: Fusion.UsedAs<number>?,
    UpgradeOffset: Fusion.UsedAs<number>?,
    SkillName: Fusion.UsedAs<string?>,
    [any]: any
}

local function getTotalAttackTime(delayBetweenTicks: number | { number }, ticks: number)
    if type(delayBetweenTicks) ~= "table" then
        delayBetweenTicks = { delayBetweenTicks }
    end

    local total = 0
    for index = 1, ticks do
        local tickTime = delayBetweenTicks[index] or delayBetweenTicks[#delayBetweenTicks] or 0
        total += tickTime
    end
    return total
end

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local unitData = scope:Fallback(props.Data, scope:KeyOf(Dependencies.UnitData, props.ID or ""))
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

    local upgradeStats = scope:KeyOf(upgradeInfo, upgrade)
    local hasUpgrade = scope:IsValid(upgradeStats, "table")

    local level = scope:KeyOf(unitData, "Level")
    local trait = scope:KeyOf(unitData, "Trait")
    local ascension = scope:KeyOf(unitData, "Ascension")
    local equipmentData = scope:KeyOf(unitData, "EquipmentData")
    local equipment = scope:Freeze(scope:KeyOf(unitData, "Equipment"))
    local statPotential = scope:Freeze(scope:KeyOf(unitData, "StatPotential"))
    local buffs = props.Buffs

    local statParameters = scope:Computed(function(use, scope: typeof(scope))
        local gameModifiers = use(Dependencies.GameModifiers)
        local statPotential = use(statPotential)
        local equipmentData = use(equipmentData)
        local equipment = use(equipment)
        local ascension = use(ascension)
        local level = use(level)
        local trait = use(trait)
        local buffs = use(buffs)

        return {
            Level = level,
            Trait = trait,
            Equipment = equipment,
            EquipmentData = equipmentData,
            StatPotential = statPotential,
            Buffs = buffs,
            Ascension = ascension,
            GameModifiers = gameModifiers
        }
    end)
    local calculatedStats = scope:Computed(function(use, scope: typeof(scope))
        local upgradeStats = use(upgradeStats) or {}
        local statParameters = use(statParameters)

        local calculatedStats = Actions.GetCalculatedStatsFromData(upgradeStats, statParameters)
        return Utils.merge(upgradeStats, calculatedStats)
    end)

    -- Stats
    local cost = scope:Fallback(props.Cost, scope:KeyOf(calculatedStats, "Cost"))
    local damage = scope:KeyOf(calculatedStats, "Damage")
    local spa = scope:KeyOf(calculatedStats, "SPA")
    local range = scope:KeyOf(calculatedStats, "Range")
    local critChance = scope:KeyOf(calculatedStats, "CritChance")
    local critDamage = scope:KeyOf(calculatedStats, "CritDamage")
    local farm = scope:KeyOf(calculatedStats, "Farm")

    -- Skill
    local skillName = scope:Fallback(props.SkillName, scope:KeyOf(calculatedStats, "SkillName"))
    local skillInfo = scope:Computed(function(use, scope: typeof(scope))
        local unitName = use(unitName)
        local skillName = use(skillName)
        return Dependencies.Information:GetUnitSkillInfo(unitName, skillName)
    end)
    local unitAttackSpeed = scope:Computed(function(use, scope: typeof(scope))
        return (use(calculatedStats) or {}).AttackSpeed or 1
    end)
    local baseSkillDuration = scope:Computed(function(use, scope: typeof(scope))
        local skillInfo = use(skillInfo)
        if skillInfo then
            local delayBeforeAttack = skillInfo.DelayBeforeAttack or 0
            local delayBetweenTicks = skillInfo.DelayBetweenTicks or 0
            local delayAfterAttack = skillInfo.DelayAfterAttack or 0
            local attackSpeed = skillInfo.AttackSpeed or 1
            local ticks = skillInfo.Ticks or 1

            local attackTime = getTotalAttackTime(delayBetweenTicks, ticks)
            local duration = delayBeforeAttack + attackTime + delayAfterAttack
            return duration / math.max(attackSpeed, 0.01)
        end
        return 0
    end)
    local skillDuration = scope:Computed(function(use, scope: typeof(scope))
        local baseDuration = use(baseSkillDuration) or 0
        local attackSpeed = use(unitAttackSpeed) or 1
        return baseDuration / math.max(attackSpeed, 0.01)
    end)
    local dps = scope:Computed(function(use, scope: typeof(scope))
        local damage = use(damage) or 0
        if damage <= 0 then
            return 0
        end

        local skillDuration = use(skillDuration) or 1
        local range = use(range) or 0
        local spa = use(spa) or 1

        local critChance = (use(critChance) or 0) / 100
        local critDamage = (use(critDamage) or 50) / 100

        local average = damage * (1 - critChance) + (damage * (1 + critDamage)) * critChance
        local rangeMultiplier = 1 --math.sqrt(range)
        local effectiveSPA = math.max(spa, skillDuration)
        return (average * rangeMultiplier) / effectiveSPA
    end)

    -- Placement Cost
    local currentYen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
    local hasSufficientYen = scope:Computed(function(use, scope: typeof(scope))
        local yen = use(currentYen)
        if yen then
            local cost = use(cost) or 0
            return yen >= cost
        end
        return true
    end)

    local output = {
        HasUpgrade = scope:And(hasUpgrade, scope:IsEqual(unclampedUpgrade, upgrade)),
        UpgradeStats = upgradeStats,
        Upgrade = upgrade,
        UpgradeOffset = props.UpgradeOffset,

        -- Stats
        StatParameters = statParameters,
        CalculatedStats = calculatedStats,
        Damage = damage,
        Farm = farm,
        SPA = spa,
        DPS = dps,
        Range = scope:KeyOf(calculatedStats, "Range"),
        CritChance = scope:KeyOf(calculatedStats, "CritChance"),
        CritDamage = scope:KeyOf(calculatedStats, "CritDamage"),

        -- Skill
        SkillName = skillName,
        SkillInfoDisplayName = scope:KeyOf(skillInfo, "DisplayName"),
        SkillDisplayName = scope:Fallback(
            scope:KeyOf(skillInfo, "DisplayName"),
            scope:KeyOf(calculatedStats, "DisplayName")
        ),
        SkillDuration = skillDuration,
        BaseSkillDuration = baseSkillDuration,
        AttackSpeed = unitAttackSpeed,
        SkillTicks = scope:KeyOf(skillInfo, "Ticks"),

        -- Hitbox
        HitboxType = scope:KeyOf(calculatedStats, "HitboxType"),
        HitboxSize = scope:KeyOf(calculatedStats, "HitboxSize"),

        -- Cost
        Cost = cost,
        HasSufficientYen = hasSufficientYen
    }
    return output
end

export type State = typeof(processor())
return processor
