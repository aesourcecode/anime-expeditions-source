const RunService = game:GetService("RunService")

const Information = require("@game/ReplicatedStorage/Shared/Information")
const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const ToshiroKit = require("./ToshiroKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const FIRE = "Fire"
const BURN_TAG = "Burn"
const MODIFIER_SOURCE = "Modifier"

const SPIKES_EFFECT = "IceSpikes"
const ZONE_EFFECT = "IceZone"
const EFFECT_DURATION = 999_999

const BOOSTED_ELEMENTS = { Storm = true, Neutral = true }
const CONTROLLED_ELEMENTS = { "Hydro", "Flame", "Terra", "Gale" }

const function isBurn(effectName: string): boolean
    return effectName == FIRE or Information.StatusEffects:HasTag(effectName, BURN_TAG)
end

const function expire(statusEffect)
    if not next(statusEffect) then
        return
    end
    statusEffect.ForceRemoved = true
    statusEffect:Destroy()
end

const function expireBurns(enemy: UnitClass.Enemy, enemyMaid: Maid.Class)
    const burns = {}
    for _, statusEffect in enemy.StatusEffects do
        if next(statusEffect) and isBurn(statusEffect.EffectName) then
            table.insert(burns, statusEffect)
        end
    end
    for _, statusEffect in burns do
        expire(statusEffect)
    end

    enemyMaid:Add(enemy.StatusEffectAdded:Connect(function(effectName, _, statusEffect)
        if isBurn(effectName) then
            expire(statusEffect)
        end
    end))
end

const function boostDamage(enemy: UnitClass.Enemy, enemyMaid: Maid.Class, multiplier: number)
    enemyMaid:Add(enemy:BeforeDamageTaken(function(damageInfo)
        const attacker = damageInfo.Unit
        const element = if attacker and next(attacker) then attacker:GetElement() else damageInfo.Element
        if element and BOOSTED_ELEMENTS[element] and damageInfo.Damage then
            damageInfo.Damage *= multiplier
        end
    end))
end

const function halveModifiers(enemy: UnitClass.Enemy, enemyMaid: Maid.Class)
    for _, element in CONTROLLED_ELEMENTS do
        const modifierResistance = enemy.ModifierResistances[element]
        if modifierResistance then
            enemyMaid:Add(enemy:AddResistance(element, -modifierResistance / 2, MODIFIER_SOURCE))
        end
    end
end

const function showEffect(unit: UnitClass.Class, effectName: string, positions: { Vector3 })
    const cframes = {}
    for _, position in positions do
        table.insert(cframes, CFrame.new(position))
    end

    unit:CastVFX({
        SkillName = effectName,
        Persistent = true,
        Duration = EFFECT_DURATION,
        ExtraTargetCFrames = cframes
    })
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    const spikeCap = parameters[1] or 3
    const damageMultiplier = parameters[2] or 1.35
    const state = ToshiroKit.GetState(unit)

    const function startZone()
        showEffect(unit, ZONE_EFFECT, state.ZoneCorners :: { Vector3 })

        const maidByEnemy: { [UnitClass.Enemy]: Maid.Class } = {}

        const function leave(enemy: UnitClass.Enemy)
            maidByEnemy[enemy]:Destroy()
            maidByEnemy[enemy] = nil
        end

        maid:Add(RunService.Heartbeat:Connect(function()
            for enemy in maidByEnemy do
                if
                    not PassiveUtils:IsValidEnemy(enemy) or not ToshiroKit.IsInZone(unit, enemy:GetCFrame().Position)
                then
                    leave(enemy)
                end
            end

            for _, enemy in unit.GameClass:GetSpawnedEnemies() do
                if maidByEnemy[enemy] or not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end
                if not ToshiroKit.IsInZone(unit, enemy:GetCFrame().Position) then
                    continue
                end

                const enemyMaid = Maid.new()
                maidByEnemy[enemy] = enemyMaid
                expireBurns(enemy, enemyMaid)
                boostDamage(enemy, enemyMaid, damageMultiplier)
                halveModifiers(enemy, enemyMaid)
            end
        end))

        maid:Add(function()
            for enemy in maidByEnemy do
                leave(enemy)
            end
        end)
    end

    maid:Add(function()
        if next(unit) and not unit.IsDestroying then
            unit:StopVFX(SPIKES_EFFECT)
            unit:StopVFX(ZONE_EFFECT)
        end
    end)

    if #state.Spikes > 0 then
        showEffect(unit, SPIKES_EFFECT, state.Spikes)
    end
    if state.ZoneCorners then
        startZone()
        return
    end

    const revokeSpikePlacement = unit:GrantAbility(ToshiroKit.Abilities.SpikePlacement)
    maid:Add(revokeSpikePlacement)
    maid:Add(state.ZoneFormed:Connect(startZone))

    maid:Add(state.SpikePlaced:Connect(function()
        showEffect(unit, SPIKES_EFFECT, state.Spikes)
        if #state.Spikes >= spikeCap then
            revokeSpikePlacement()
            ToshiroKit.FormZone(unit)
        end
    end))
end
