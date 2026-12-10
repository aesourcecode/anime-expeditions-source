local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
While active:
- Each attack creates {1} chains
- Each chain deals {2}% of this unit's current damage
- Chains bounce between enemies

If there are fewer than {1} enemies:
- Chains bounce between the existing enemies

If there's only 1 enemy:
- All chains hit the same enemy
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
    local chainAmount = parameters[1] or 5
    local chainDamageMulti = parameters[2] and parameters[2] / 100 or 0.1

    maid:Add(unit.AttackStarted:Connect(function(skillName, attackType, damageInfo)
        if attackType ~= "Default" then
            return
        end

        local targetId = damageInfo.TargetId
        if not targetId then
            return
        end

        local currentEnemy = unit:GetEnemyFromId(targetId)
        if not PassiveUtils:IsValidEnemy(currentEnemy) then
            return
        end

        local direction = -1
        local hitCount = 0
        local damage = unit:GetDamage() * chainDamageMulti

        while hitCount < chainAmount and PassiveUtils:IsValidEnemy(currentEnemy) do
            local target = getNextChainEnemy(unit, currentEnemy, direction)
            if not target then
                direction *= -1
                target = getNextChainEnemy(unit, currentEnemy, direction)
            end
            if not target then
                target = currentEnemy
            end

            unit:DamageEnemy(target, { Damage = damage, AttackType = "Extra" })

            hitCount += 1
            currentEnemy = target
        end
    end))
end
