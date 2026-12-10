local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require("@packages/Signal")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Byakuya's passives, equipment passives and abilities (not a passive itself)
local ByakuyaKit = {}

ByakuyaKit.Skills = {
    PetalExecution = "Skill2",
    BlossomingSlash = "Skill3"
}

ByakuyaKit.Passives = {
    PrideOnTheBlade = "ByakuyaPassive3"
}

ByakuyaKit.Abilities = {
    ThousandBlossomDomain = "ByakuyaAbility3"
}

-- Unit modifier keys (see UnitModifiers)
ByakuyaKit.Modifiers = {
    BrokenCodaDamageBonus = "ByakuyaBrokenCodaDamageBonus", -- Sum: added by Pride on the Blade
    BrokenCodaMultiplier = "ByakuyaBrokenCodaMultiplier", -- Product: doubled by Thousand-Blossom Domain
    PrideBleedScaling = "ByakuyaPrideBleedScaling", -- Latest: set by Thousand-Blossom Domain
    AllEnemiesMovespeedRelated = "ByakuyaAllEnemiesMovespeedRelated"
}

-- Shared by the base and equipment versions, so the two never stack
ByakuyaKit.StackIds = {
    PrecipiceDamage = "ByakuyaPassive2_Damage",
    PrecipiceRange = "ByakuyaPassive2_Range"
}

-- Lower runs first: the player's Flash Blossom never waits behind a queued Broken Coda
-- follow-up
ByakuyaKit.FollowUpPriority = {
    FlashBlossom = -2,
    BrokenCoda = -1
}

ByakuyaKit.BrokenCodaPendingKey = "ByakuyaBrokenCoda"

export type State = {
    LastBrokenCodaFollowUp: number,
    PrecipiceTier: number,
    IsFullyReleased: boolean,
    DomainAbility: string?,
    Changed: Signal.Signal<>
}

-- State that must outlive a passive refresh: passive maids are rebuilt every time a
-- passive is re-added (e.g. passives disabled then enabled), which would otherwise reset
-- these
local stateByUnit = setmetatable({}, { __mode = "k" })

function ByakuyaKit.GetState(unit: UnitClass.Class): State
    local state = stateByUnit[unit]
    if not state then
        state = {
            LastBrokenCodaFollowUp = -math.huge,
            PrecipiceTier = 0,
            IsFullyReleased = false,
            Changed = Signal.new()
        }
        stateByUnit[unit] = state
    end
    return state
end

function ByakuyaKit.GetDomainAbility(unit: UnitClass.Class): string
    return ByakuyaKit.GetState(unit).DomainAbility or ByakuyaKit.Abilities.ThousandBlossomDomain
end

function ByakuyaKit.SetDomainAbility(unit: UnitClass.Class, abilityName: string?)
    local state = ByakuyaKit.GetState(unit)
    state.DomainAbility = abilityName
    state.Changed:Fire()
end

function ByakuyaKit.SetFullyReleased(unit: UnitClass.Class, isFullyReleased: boolean)
    local state = ByakuyaKit.GetState(unit)
    state.IsFullyReleased = isFullyReleased
    state.Changed:Fire()
end

-- // Broken Coda Thousand-Blossom Domain doubles every Broken Coda value: damage bonus,
-- follow-up damage and cooldown
function ByakuyaKit.GetBrokenCodaMultiplier(unit: UnitClass.Class): number
    return unit:GetModifier(ByakuyaKit.Modifiers.BrokenCodaMultiplier, "Product") or 1
end

function ByakuyaKit.GetBrokenCodaDamageBonus(unit: UnitClass.Class, baseBonus: number): number
    local extraBonus = unit:GetModifier(ByakuyaKit.Modifiers.BrokenCodaDamageBonus, "Sum") or 0
    return (baseBonus + extraBonus) * ByakuyaKit.GetBrokenCodaMultiplier(unit)
end

function ByakuyaKit.GetBrokenCodaCooldown(unit: UnitClass.Class, baseCooldown: number): number
    return baseCooldown * ByakuyaKit.GetBrokenCodaMultiplier(unit)
end

function ByakuyaKit.HasMovespeedModifier(unit: UnitClass.Class, enemy: UnitClass.Enemy): boolean
    if (unit:GetModifier(ByakuyaKit.Modifiers.AllEnemiesMovespeedRelated, "Sum") or 0) > 0 then
        return true
    end
    return enemy:HasModifierFlag("MovespeedRelated")
end

-- // Precipice Flower 0: no Dismember, 1: Dismember, 2: Dismember applied by a
-- $BleachCategory unit
function ByakuyaKit.GetDismemberTier(enemy: UnitClass.Enemy): number
    local tier = 0

    for _, statusEffect in enemy.StatusEffects do
        if statusEffect.EffectName ~= "Dismember" then
            continue
        end
        tier = 1

        -- Tags are copied when the effect is applied, so selling the applier doesn't drop
        -- the tier
        local sourceTags = statusEffect.SourceTags
        if sourceTags and sourceTags.BleachCategory then
            return 2
        end

        local sourceUnit = statusEffect.Unit
        if sourceUnit and next(sourceUnit) and sourceUnit:GetTags().BleachCategory then
            return 2
        end
    end

    return tier
end

return ByakuyaKit
