local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Attack:
    - Inflict enemies with $ChosoMark
    $ChosoMarked enemies will $ChosoExplode after {1} seconds dealing {2}% of Blood's current damage.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local explosionDelay = parameters[1] or 1
    local explosionDamageMulti = parameters[2] and parameters[2] / 100 or 0.1

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not enemy or not enemy.Alive then
            return
        end
        if damageInfo.AttackType ~= "Default" and damageInfo.SkillName ~= "PiercingBlood" then
            return
        end
        if enemy:HasStatusEffect("ChosoMark") then
            return
        end

        local effectParams = {
            Duration = explosionDelay,
            CanStack = false
        }
        local mark = unit:ApplyStatusEffect(enemy, "ChosoMark", effectParams)
        if not mark then
            return
        end

        local delayedThread = unit.MatchTimeManager:Delay(explosionDelay, function()
            local bathCFrame = enemy:GetCFrame()
            unit:GetSignal("CreateBloodPool"):Fire(bathCFrame)
            unit:DamageEnemy(enemy, {
                Damage = unit:GetDamage() * explosionDamageMulti,
                AttackType = "Extra"
            })
        end)

        maid:Add(delayedThread)
        unit.Maid:Add(delayedThread)
        enemy.Maid:Add(delayedThread)
    end))
end
