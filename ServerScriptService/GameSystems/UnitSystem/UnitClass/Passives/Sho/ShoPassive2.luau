local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
During $TimeStop, enemies inflicted by this unit's $Fire:

- Spread an instance of $Fire to {1} of the closest enemies

When $TimeStop ends, enemies which had $Fire spread onto them:

- Take damage equal to {2}% of the damage dealt by this unit during $TimeStop
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local spreadCount = parameters[1] or 1
    local accumulatedDamageMulti = parameters[2] and parameters[2] / 100 or 1

    local activeTimeStops = {}
    local activeTimeStopCount = 0
    local trackedEnemies = {}
    local accumulatedDamage = {}

    local function clearTrackedEnemies()
        for enemy, enemyMaid in table.clone(trackedEnemies) do
            if enemyMaid then
                enemyMaid:Destroy()
            end
            trackedEnemies[enemy] = nil
        end
        table.clear(accumulatedDamage)
    end

    local function dealAccumulatedDamage()
        local damageByEnemy = table.clone(accumulatedDamage)
        clearTrackedEnemies()

        for enemy, damage in damageByEnemy do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            if not damage or damage <= 0 then
                continue
            end

            unit:DamageEnemy(enemy, {
                Damage = damage * accumulatedDamageMulti,
                AttackType = "Extra",
                SkillName = script.Name
            })
        end
    end

    local function trackSpreadEnemy(enemy)
        if trackedEnemies[enemy] then
            return
        end

        local enemyMaid = Maid.new()
        trackedEnemies[enemy] = enemyMaid
        accumulatedDamage[enemy] = 0
        maid:Add(enemyMaid)

        enemyMaid:Add(enemy.Destroyed:Once(function()
            trackedEnemies[enemy] = nil
            accumulatedDamage[enemy] = nil
        end))
    end

    local function spreadBurn(enemy)
        if spreadCount <= 0 then
            return
        end
        if activeTimeStopCount <= 0 then
            return
        end
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local originPosition = enemy:GetCFrame().Position
        local enemies = unit:GetEnemiesInRange()

        table.sort(enemies, function(a, b)
            local distanceA = (a:GetCFrame().Position - originPosition).Magnitude
            local distanceB = (b:GetCFrame().Position - originPosition).Magnitude
            return distanceA < distanceB
        end)

        local appliedCount = 0
        for _, targetEnemy in enemies do
            if appliedCount >= spreadCount then
                break
            end
            if targetEnemy == enemy then
                continue
            end
            if not PassiveUtils:IsValidEnemy(targetEnemy) then
                continue
            end

            local spreadEffect = unit:ApplyStatusEffect(targetEnemy, "Fire", {
                ShoPassive1Burn = true,
                ShoPassive2SpreadBurn = true,
                IgnoreCooldown = true,
                CooldownId = HttpService:GenerateGUID(false)
            })
            if not spreadEffect then
                continue
            end

            trackSpreadEnemy(targetEnemy)
            appliedCount += 1
        end
    end

    local function trackTimeStop(statusEffect)
        if activeTimeStops[statusEffect] then
            return
        end

        activeTimeStops[statusEffect] = true
        activeTimeStopCount += 1

        statusEffect.Maid:Add(function()
            if not activeTimeStops[statusEffect] then
                return
            end

            activeTimeStops[statusEffect] = nil
            activeTimeStopCount = math.max(activeTimeStopCount - 1, 0)

            if activeTimeStopCount <= 0 then
                dealAccumulatedDamage()
            end
        end)
    end

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect, params)
        if statusEffect.EffectName == "TimeStop" then
            trackTimeStop(statusEffect)
            return
        end

        if statusEffect.EffectName ~= "Fire" then
            return
        end
        if not params.ShoPassive1Burn then
            return
        end
        if params.ShoPassive2SpreadBurn then
            return
        end

        spreadBurn(enemy)
    end))

    maid:Add(unit.DealtDamage:Connect(function(dealtDamage, enemy)
        if activeTimeStopCount <= 0 then
            return
        end
        if not trackedEnemies[enemy] then
            return
        end
        if not dealtDamage or dealtDamage <= 0 then
            return
        end

        accumulatedDamage[enemy] = (accumulatedDamage[enemy] or 0) + dealtDamage
    end))

    maid:Add(function()
        table.clear(activeTimeStops)
        activeTimeStopCount = 0
        clearTrackedEnemies()
    end)
end
