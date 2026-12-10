const Maid = require("@packages/Maid")
const TableUtils = require("@game/ReplicatedStorage/Shared/Utils/Table")
const ToshiroKit = require("./ToshiroKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const FROSTBITE = "Frostbite"
const STATUS_EFFECT_ATTACK = "StatusEffect"
const HYDRO = { Element = "Hydro", IgnoresResistanceModifier = true }

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    const frostbiteScaling = (parameters[1] or 25) / 100
    const frostbiteDuration = parameters[2] or 8

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if damageInfo.AttackType ~= STATUS_EFFECT_ATTACK then
            damageInfo.ExtraElements = { HYDRO }
        end
    end))

    maid:Add(unit:BeforeAttackDamage(function(attackParams)
        if attackParams.StatusEffects then
            return
        end

        attackParams.StatusEffects = TableUtils.Merge(unit:GetStatusEffects(), {
            [FROSTBITE] = {
                Scaling = frostbiteScaling,
                Duration = frostbiteDuration,
                Ticks = math.max(math.round(frostbiteDuration), 1),
                DelayFirstTick = true
            }
        })
    end))

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= FROSTBITE or not ToshiroKit.IsInZone(unit, enemy:GetCFrame().Position) then
            return
        end

        const expiryDamage = (statusEffect.Damage or 0) * frostbiteScaling
        statusEffect.Ended:Connect(function(isEnemyAlive)
            if not isEnemyAlive or not next(unit) or unit.IsDestroying then
                return
            end

            unit:DamageEnemy(enemy, {
                Damage = expiryDamage,
                DamageType = FROSTBITE,
                AttackType = STATUS_EFFECT_ATTACK,
                IsCrit = false
            })
        end)
    end))
end
