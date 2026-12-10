local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds summon a $LightningStrike on the strongest enemy in this unit's range:
- $LightningStrike deals {2}% of this unit's damage
- $LightningStrike will chain between {3} enemies
- Each chain deals {4}% of this unit's current damage
- Each chain will also apply $Freeze
]]

local function getNextChainEnemy(
    unit: UnitClass.Class,
    currentEnemy: UnitClass.Enemy,
    direction: number
): UnitClass.Enemy?
    local currentCFrame = currentEnemy:GetCFrame()
    if not currentCFrame then
        return
    end

    local currentProgress = PassiveUtils:GetTotalPathProgress(currentEnemy)
    local currentPathIndex = currentEnemy:GetPathIndex()
    local closestEnemy = nil
    local closestDistance = math.huge

    for _, enemy in unit:GetEnemiesInRange(5, currentCFrame) do
        if enemy == currentEnemy then
            continue
        end
        if not PassiveUtils:IsValidEnemy(enemy) then
            continue
        end
        if enemy:GetPathIndex() ~= currentPathIndex then
            continue
        end

        local enemyProgress = PassiveUtils:GetTotalPathProgress(enemy)
        if direction < 0 and enemyProgress >= currentProgress then
            continue
        end
        if direction > 0 and enemyProgress <= currentProgress then
            continue
        end

        local distance = math.abs(currentProgress - enemyProgress)
        if distance < closestDistance then
            closestEnemy = enemy
            closestDistance = distance
        end
    end

    return closestEnemy
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local interval = parameters[1] or 5
    local lightingDamageMulti = parameters[2] and parameters[2] / 100 or 0.1

    local chainLength = parameters[3] or 3
    local chainDamageMulti = parameters[4] and parameters[4] / 100 or 0.1

    local newTimer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Storm",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        local strongestEnemy = unit:GetStrongestEnemyInRange()
        if not strongestEnemy or not next(strongestEnemy) then
            newTimer:AddProgress(interval - 1)
            return
        end

        local damage = unit:GetDamage()
        local strongestCFrame = strongestEnemy:GetCFrame()
        unit:CastVFX({
            SkillName = "LightningStrike",
            VFXName = "Enel",
            TargetCFrame = strongestCFrame,
            PlaySeparate = true
        })
        unit:DamageEnemy(strongestEnemy, { Damage = damage * lightingDamageMulti, AttackType = "Extra" })

        local currentEnemy = strongestEnemy
        local direction = -1
        local hitCount = 0
        local chainDamage = damage * chainDamageMulti

        while hitCount < chainLength and PassiveUtils:IsValidEnemy(currentEnemy) do
            local enemy = getNextChainEnemy(unit, currentEnemy, direction)
            if not enemy then
                direction *= -1
                enemy = getNextChainEnemy(unit, currentEnemy, direction)
            end
            if not enemy then
                break
            end

            unit:ApplyStatusEffect(enemy, "Freeze")
            unit:DamageEnemy(enemy, { Damage = chainDamage, AttackType = "Extra" })

            hitCount += 1
            currentEnemy = enemy
        end
    end))
end
