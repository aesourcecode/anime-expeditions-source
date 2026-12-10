--[[

RukiaEVOAbility1

Reprimand of Bright Haze. Her thermometer drops to -{1} degrees. As the Bankai bursts,
every enemy in her range or ever $Frozen is $Frozen for {2}s, ignoring lockouts, putting
out its $Burns and dealing {3}% of her damage a second. Each also gets a $Fragile that
never expires, enhanced by +{4}% against $Hydro and -{5}% against $Flame.

For {7}s after the ability, her next attack is met with an uncleansable {8}s stun instead.
Either way she then warms back up. $RukiaEVOPassive3 halves both while $Byakuya is on the
map.

--]]

const Information = require("@game/ReplicatedStorage/Shared/Information")
const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const RukiaEVOKit = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass/Passives/RukiaEVO/RukiaEVOKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const FREEZE = "Freeze"
const FRAGILE = "Fragile"
const FIRE = "Fire"
const BURN_TAG = "Burn"

const Ability = {}

const function isFireDoT(effectName: string): boolean
    return effectName == FIRE or Information.StatusEffects:HasTag(effectName, BURN_TAG)
end

const function extinguish(enemy: UnitClass.Enemy)
    const fireDoTs = {}
    for _, statusEffect in enemy.StatusEffects do
        if next(statusEffect) and isFireDoT(statusEffect.EffectName) then
            table.insert(fireDoTs, statusEffect)
        end
    end

    for _, statusEffect in fireDoTs do
        if not next(statusEffect) then
            continue
        end
        statusEffect.ForceRemoved = true
        statusEffect:Destroy()
    end
end

const function wasEverFrozen(enemy: UnitClass.Enemy): boolean
    return enemy:HasStatusEffect(FREEZE) or (enemy:GetAttribute(FREEZE .. "ApplyCount") or 0) > 0
end

function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return #unit:GetEnemiesInRange() > 0
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class)
    const coldestTemperature = -(parameters[1] or 273.15)
    const freezeDuration = parameters[2] or 5
    const freezeDamagePerSecond = (parameters[3] or 100) / 100
    const hydroEnhancement = (parameters[4] or 10) / 100
    const flameEnhancement = (parameters[5] or 20) / 100
    const riskWindow = parameters[7] or 20
    const riskStun = parameters[8] or 10

    const state = RukiaEVOKit.GetState(unit)

    const function reprimand()
        const targets = {}
        for _, enemy in unit:GetEnemiesInRange() do
            targets[enemy] = true
        end
        for _, enemy in unit.GameClass:GetSpawnedEnemies() do
            if wasEverFrozen(enemy) then
                targets[enemy] = true
            end
        end

        const freezeTicks = math.max(math.round(freezeDuration), 1)
        for enemy in targets do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            extinguish(enemy)
            unit:ApplyStatusEffect(enemy, FREEZE, {
                Duration = freezeDuration,
                Scaling = freezeDamagePerSecond * freezeDuration,
                Ticks = freezeTicks,
                DelayFirstTick = true,
                IgnoreCooldown = true
            })

            enemy:RemoveStatusEffectByName(FRAGILE)
            unit:ApplyStatusEffect(enemy, FRAGILE, {
                Duration = math.huge,
                IgnoreDuration = true,
                IgnoreCooldown = true,
                HydroIncrease = state.FragileBonus + hydroEnhancement,
                FlameReduction = state.FragileBonus + flameEnhancement
            })
        end
    end

    const function openRiskWindow()
        if not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
            return
        end

        const drawbackScale = RukiaEVOKit.GetDrawbackScale(unit)
        const windowMaid = Maid.new()
        abilityMaid:Add(windowMaid)

        local isOpen = true
        const function close()
            if not isOpen then
                return
            end
            isOpen = false
            windowMaid:Destroy()
            RukiaEVOKit.WarmUp(unit)
        end

        windowMaid:Add(unit:BeforeAttackDamage(function(_attackParams: UnitClass.AttackParams, _targetId: string)
            task.defer(function()
                if not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
                    return
                end
                unit:Stun({
                    Duration = riskStun * drawbackScale,
                    Source = unit.ID,
                    Uncleansable = true
                })
            end)
            close()
        end))
        abilityMaid:Add(unit.TimeManager:Delay(riskWindow * drawbackScale, close))
    end

    RukiaEVOKit.SetTemperature(unit, coldestTemperature)

    const attackParams: UnitClass.AttackParams = {
        Damage = 0,
        HitboxType = "Full",
        IgnoreTarget = true,
        AttackType = "Ability"
    }

    local attackId = nil
    abilityMaid:Add(unit.AttackStarted:Connect(function(
        _skillName: string,
        _attackType: string,
        attackInfo: UnitClass.AttackEventData
    )
        if attackInfo.AttackParams == attackParams then
            attackId = attackInfo.AttackId
        end
    end))
    abilityMaid:Add(unit.AttackTicked:Connect(function(
        _targetId: string,
        _attackDelays: {},
        _hitboxResult: {},
        tickedAttackId: string
    )
        if attackId and tickedAttackId == attackId then
            reprimand()
        end
    end))

    unit:StopAttack()
    const queuedAttack = unit:QueueAttack(script.Name, attackParams, -2)
    queuedAttack.Stopped:Once(openRiskWindow)
end

return Ability
