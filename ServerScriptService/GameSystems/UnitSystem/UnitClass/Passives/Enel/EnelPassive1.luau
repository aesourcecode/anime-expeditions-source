local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has $EnelMeter, starting at 0. Applies $Electricity on hit to the {4} strongest
enemies. Every time a $Stun is activated from $Electricity:
- Increase $EnelMeter by {1} (Capacity: {2}) For each point in the meter:
- Increase this units $Electricity damage dealt by {3}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local meterIncrease = parameters[1] or 1
    local meterCapacity = parameters[2] or 100
    local damageIncrease = parameters[3] and parameters[3] / 100 or 0
    local electricityTargets = parameters[4] or 3
    local electricityEffects = {}

    local enelMeter = unit:GetMeter(script.Name, {
        DisplayName = "Voltage Meter",
        MaxValue = meterCapacity,
        Passive = parameters.Passive,
        FillGradient = "Storm"
    })
    maid:Add(enelMeter)

    local function updateElectricityDamage()
        local multiplier = 1 + (enelMeter:GetValue() * damageIncrease)

        for statusEffect, baseScaling in electricityEffects do
            statusEffect.Scaling = baseScaling * multiplier
        end
    end

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= "Electricity" then
            return
        end

        electricityEffects[statusEffect] = statusEffect.Scaling
        updateElectricityDamage()

        statusEffect.Maid:Add(function()
            electricityEffects[statusEffect] = nil
        end)
    end))

    maid:Add(unit:BeforeAttackStarted(function(attackParams: UnitClass.AttackParams)
        local statusEffects = attackParams.StatusEffects or unit:GetStatusEffects()
        if not statusEffects.Electricity then
            return
        end

        attackParams.StatusEffects = {}
        for effectName, effectInfo in statusEffects do
            if effectName == "Electricity" then
                continue
            end
            attackParams.StatusEffects[effectName] = effectInfo
        end
    end))

    maid:Add(unit.AttackTicked:Connect(function(targetId, attackDelays, hitboxResult)
        local enemies = {}

        for enemyId in hitboxResult do
            local enemy = unit:GetEnemyFromId(enemyId)
            if not enemy or not next(enemy) or not enemy.Alive then
                continue
            end
            table.insert(enemies, enemy)
        end

        table.sort(enemies, function(a, b)
            local aScore = (a:GetHealth() or 0) + (a:GetShield() or 0) + (a:GetOverhealth() or 0)
            local bScore = (b:GetHealth() or 0) + (b:GetShield() or 0) + (b:GetOverhealth() or 0)
            return aScore > bScore
        end)

        for index = 1, math.min(electricityTargets, #enemies) do
            local enemy = enemies[index]
            unit:ApplyStatusEffect(enemy, "Electricity")
        end
    end))

    maid:Add(unit:GetSignal("ElectricityStunned"):Connect(function()
        enelMeter:Add(meterIncrease)
    end))

    maid:Add(enelMeter.Changed:Connect(updateElectricityDamage))

    maid:Add(function()
        table.clear(electricityEffects)
    end)
end
