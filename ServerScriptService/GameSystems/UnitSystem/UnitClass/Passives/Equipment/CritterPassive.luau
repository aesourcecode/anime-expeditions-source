local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When this unit applies $Fire to a target:
- The next $DoT applied after will deal {1}% increased damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0
    local pendingEnemies = {}
    local trackedEnemies = {}

    local function isDamageDot(statusEffect): boolean
        if not statusEffect or not next(statusEffect) then
            return false
        end
        if not Information.StatusEffects:HasTag(statusEffect.EffectName, "Damage") then
            return false
        end

        return statusEffect.Scaling > 0 and statusEffect.Ticks > 0
    end

    local function clearEnemy(enemy)
        pendingEnemies[enemy] = nil
        trackedEnemies[enemy] = nil
    end

    local function trackEnemy(enemy)
        if trackedEnemies[enemy] then
            return
        end

        trackedEnemies[enemy] = true
        maid:Add(enemy.Destroyed:Once(function()
            clearEnemy(enemy)
        end))
    end

    local function boostStatusEffect(enemy, statusEffect)
        local attackId = statusEffect.AttackId

        statusEffect.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if damageInfo.AttackType ~= "StatusEffect" then
                return
            end
            if damageInfo.Unit ~= unit then
                return
            end
            if damageInfo.AttackId ~= attackId then
                return
            end
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end

            damageInfo.Damage += damageInfo.Damage * damageIncrease
        end))
    end

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        if pendingEnemies[enemy] and isDamageDot(statusEffect) then
            pendingEnemies[enemy] = nil
            boostStatusEffect(enemy, statusEffect)
        end

        if statusEffect.EffectName == "Fire" then
            pendingEnemies[enemy] = true
            trackEnemy(enemy)
        end
    end))

    maid:Add(function()
        table.clear(pendingEnemies)
        table.clear(trackedEnemies)
    end)
end
