local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Anytime this unit hits an enemy with $Freeze:
 - Deal {1}% of this unit's current damage around the enemy

When $Freeze expires from an enemy:
 - $Slow enemy by {2}%

If an enemy dies with $Freeze:
 - {3} nearest enemies will take {4}% of this unit's current damage
]]

local SHATTER_RANGE = 5

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local shatterDamageMulti = parameters[1] and parameters[1] / 100 or 0.5
    local slowMultiplier = parameters[2] and parameters[2] / 100 or 0.3
    local deathTargets = parameters[3] or 5
    local deathDamageMulti = parameters[4] and parameters[4] / 100 or 0.5

    maid:Add(PassiveUtils:ConnectAttack(unit, nil, function(damageInfo)
        if damageInfo.SkillName == script.Name then
            return
        end

        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if not enemy:HasStatusEffect("Freeze") then
            return
        end

        local origin = enemy:GetCFrame()
        if not origin then
            return
        end

        local attackInfo = {
            Damage = unit:GetDamage() * shatterDamageMulti,
            AttackType = "Extra",
            SkillName = script.Name
        }
        PassiveUtils:DamageEnemiesFromPosition(unit, SHATTER_RANGE, origin, attackInfo)
    end))

    maid:Add(unit:GetSignal("WaterMagicianFreezeEnded"):Connect(function(enemy: UnitClass.Enemy, diedFrozen: boolean?)
        if not enemy or not next(enemy) then
            return
        end

        if not diedFrozen then
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end
            unit:ApplyStatusEffect(enemy, "Slow", { SpeedScaling = slowMultiplier })
            return
        end

        local deathCFrame = enemy:GetCFrame()
        if not deathCFrame then
            return
        end

        local enemies = {}
        for _, target in PassiveUtils:GetEnemiesInRange(unit, { Blacklist = { enemy } }) do
            if not PassiveUtils:IsValidEnemy(target) then
                continue
            end
            if not target:GetCFrame() then
                continue
            end
            table.insert(enemies, target)
        end
        if #enemies == 0 then
            return
        end

        table.sort(enemies, function(a, b)
            local magA = GeneralUtils:GetMagnitude(deathCFrame, a:GetCFrame())
            local magB = GeneralUtils:GetMagnitude(deathCFrame, b:GetCFrame())
            return magA < magB
        end)

        local damage = unit:GetDamage() * deathDamageMulti
        for index, target in enemies do
            if index > deathTargets then
                break
            end
            unit:DamageEnemy(target, { Damage = damage, AttackType = "Extra", SkillName = script.Name })
        end
    end))
end
