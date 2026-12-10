local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When an enemy has the maximum amount of $Scorched stacks currently applied to them:

- This unit's $FireDoT will always critically strike on that enemy

Each enemy with max $Scorched stacks in this unit's range will:

- Increase this unit's critical damage by {1}% (Capacity: {2}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local critDamageIncrease = parameters[1] or 10
    local critDamageCapacity = parameters[2] or 100
    local gameClass = unit.GameClass
    local trackedEnemies = {}
    local critDamageBuff = nil
    local critDamageBuffMaid = Maid.new()
    maid:Add(critDamageBuffMaid)

    local function getScorchedStackCapacity(): number
        return unit.ScorchedStackCapacity or 1
    end

    local function hasMaxScorched(enemy): boolean
        local stackCapacity = getScorchedStackCapacity()
        return enemy:GetStatusEffectCount("Scorched") >= stackCapacity
    end

    local function getMaxScorchedEnemyCount(): number
        local maxedEnemies = 0

        for _, enemy in unit:GetEnemiesInRange() do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            if not hasMaxScorched(enemy) then
                continue
            end

            maxedEnemies += 1
        end

        return maxedEnemies
    end

    local function updateCritDamageBuff()
        local maxedEnemies = getMaxScorchedEnemyCount()
        local critDamageValue = math.min(maxedEnemies * critDamageIncrease, critDamageCapacity)

        if critDamageValue > 0 then
            if critDamageBuff and next(critDamageBuff) then
                if critDamageBuff:GetValue() ~= critDamageValue then
                    critDamageBuff:SetValue(critDamageValue)
                end
                return
            end

            critDamageBuff = unit:ApplyBuff(unit, {
                Stat = "CritDamage",
                Type = "Add",
                Value = critDamageValue,
                SourceText = "$" .. script.Name,
                StackId = "BenimaruPassive2_CritDamage"
            })
            critDamageBuffMaid.CritDamage = critDamageBuff
            return
        end

        critDamageBuff = nil
        critDamageBuffMaid.CritDamage = nil
    end

    local function isFireDotSource(sourceUnit): boolean
        if sourceUnit == unit then
            return true
        end
        if not PassiveUtils:IsValidUnit(sourceUnit) then
            return false
        end
        if not sourceUnit:IsClone() then
            return false
        end
        if not unit.Clones then
            return false
        end

        return table.find(unit.Clones, sourceUnit) ~= nil
    end

    local function trackEnemy(enemy)
        if trackedEnemies[enemy] then
            return
        end
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local enemyMaid = Maid.new()
        trackedEnemies[enemy] = enemyMaid
        maid:Add(enemyMaid)

        enemyMaid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if not isFireDotSource(damageInfo.Unit) then
                return
            end
            if damageInfo.AttackType ~= "StatusEffect" then
                return
            end
            if damageInfo.DamageType ~= "Fire" then
                return
            end
            if not hasMaxScorched(enemy) then
                return
            end
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end

            if not damageInfo.IsCrit then
                damageInfo.Damage = unit:GetCritDamage(damageInfo.Damage)
                damageInfo.IsCrit = true
            end
        end))

        enemyMaid:Add(enemy.Destroyed:Once(function()
            trackedEnemies[enemy] = nil
            updateCritDamageBuff()
            enemyMaid:Destroy()
        end))

        enemyMaid:Add(function()
            if trackedEnemies[enemy] == enemyMaid then
                trackedEnemies[enemy] = nil
            end
        end)
    end

    for _, enemy in gameClass.Enemies do
        trackEnemy(enemy)
    end

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= "Scorched" then
            return
        end

        updateCritDamageBuff()
    end))

    maid:Add(gameClass.EnemyAdded:Connect(trackEnemy))
    maid:Add(PassiveUtils:RunInterval(unit, 0.5, updateCritDamageBuff))
    maid:Add(function()
        table.clear(trackedEnemies)
    end)

    updateCritDamageBuff()
end
