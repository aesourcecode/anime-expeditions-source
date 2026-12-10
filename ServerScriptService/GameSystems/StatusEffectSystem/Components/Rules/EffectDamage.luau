local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local StatUtils = require(ReplicatedStorage.Shared.UnitUtils.StatUtils)
local Types = require(script.Parent.Parent.Types)

--[[
How a status effect damages its target: the shield rule, DoT crit, the attack info it
sends and crediting the damage to its unit.

Shared by StatusEffectClass and BaseEffect. Callers work out the tick's base damage
themselves (it depends on how they track ticks) and pass it in
]]

local EffectDamage = {}

-- A tick's share of `damage * scaling` over `ticks` ticks
function EffectDamage.GetTickDamage(damage: number?, scaling: number?, ticks: number?): number
    if not scaling then
        return 0
    end
    return (damage or 0) * scaling / (ticks or 1)
end

function EffectDamage.GetCritDamage(effect: Types.RuleEffect, baseDamage: number): number
    local unit = effect.Unit
    return unit and next(unit) and unit:GetCritDamage(baseDamage) or baseDamage
end

local function creditUnit(unit, damage: number?, target, damageInfo)
    if not unit or not next(unit) then
        return
    end
    if not damage or damage <= 0 then
        return
    end

    unit:AddTotalDamage(damage)
    unit.DealtDamage:Fire(damage, target, damageInfo)
end

function EffectDamage.AddTotalDamage(effect: Types.RuleEffect, damage: number, target, damageInfo)
    creditUnit(effect.Unit, damage, target, damageInfo)
end

-- Deals one tick. Blocked (0) by a shield unless the effect can damage shields. Rolls DoT
-- crit, fires Ticked and credits the unit. Returns the damage the target took
function EffectDamage.DealTick(
    effect: Types.RuleEffect,
    tickIndex: number?,
    totalTicks: number,
    tickDamage: number,
    decayedTickDamage: number
): number
    local effectName = effect.EffectName
    local unit = effect.Unit
    local target = effect.Target
    local owner = unit and next(unit) and unit:GetOwner()
    local source = unit and next(unit) and unit.ID

    if not target or not next(target) or not target.Alive then
        return 0
    end

    local effectInfo = Information.StatusEffects.Effects[effectName]
    local canDamageShield = effectInfo.DamageShield or effect.DamageShield
    if target:GetShield() > 0 and not canDamageShield then
        return 0
    end

    local dotCritChance = 0
    if unit and next(unit) then
        dotCritChance = unit:GetStat("DoTCrit") or 0
        if Information.StatusEffects:HasTag(effectName, "Burn") then
            dotCritChance += unit:GetStat("BurnDoTCrit") or 0
        end
    end
    local isCrit = StatUtils:IsCrit(dotCritChance)

    local damage = if isCrit then EffectDamage.GetCritDamage(effect, tickDamage) else tickDamage
    local decayedDamage = if isCrit then EffectDamage.GetCritDamage(effect, decayedTickDamage) else decayedTickDamage

    local attackInfo = {
        Tick = tickIndex,
        TotalTicks = totalTicks,
        AttackId = effect.AttackId,
        DamageType = effectName,
        AttackType = "StatusEffect",
        Source = source,
        Unit = unit,
        Element = effect.Element,
        Archetype = effect.Archetype,
        Owner = owner,
        IsCrit = isCrit,
        DecayedDamage = decayedDamage
    }

    if damage > 0 then
        local damageInfo = target:TakeDamage(damage, attackInfo)
        local receivedDamage = damageInfo.TakenDamage

        -- A listener on that damage can remove the effect. The unit still dealt it
        if next(effect) then
            effect.Ticked:Fire(receivedDamage, tickIndex)
        end
        creditUnit(unit, receivedDamage, target, damageInfo)
        return receivedDamage
    end

    return 0
end

-- True damage that ignores the shield rule and DoT crit (e.g. an execute). Credits the
-- unit. Returns the target's TakeDamage result, or nil if it couldn't take damage
function EffectDamage.DealTrueDamage(effect: Types.RuleEffect, damage: number)
    local target = effect.Target
    if not target or not next(target) or not target.Alive then
        return nil
    end

    local unit = effect.Unit
    local hasUnit = unit and next(unit)

    local takenDamageInfo = target:TakeDamage(damage, {
        ForcedDamage = damage,
        TrueDamage = true,
        AttackId = effect.AttackId,
        DamageType = effect.EffectName,
        AttackType = "StatusEffect",
        Source = if hasUnit then unit.ID else nil,
        Unit = if hasUnit then unit else nil,
        Owner = if hasUnit then unit:GetOwner() else nil,
        Element = effect.Element,
        Archetype = effect.Archetype
    })

    if takenDamageInfo then
        creditUnit(unit, takenDamageInfo.TakenDamage, target, takenDamageInfo)
    end
    return takenDamageInfo
end

return EffectDamage
