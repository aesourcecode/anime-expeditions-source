local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    - Every upgrade gain {1}% crit chance (Cap of {2}%)
    - Every attack leave $HinataMark on enemy (Cap of {3} enemies)
    - After this unit crit, remove marks and deal {4}% of current damage to marked enemies
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local markedEnemies = {}
    local critChancePerUpgrade = parameters[1] or 10
    local critChanceCap = parameters[2] or 20
    local markedEnemiesCap = parameters[3] or 5
    local damageMulti = parameters[4] and parameters[4] / 100 or 0.1
    local buff: UnitClass.Buff = nil

    maid:Add(unit.Upgraded:Connect(function()
        local newValue = math.min(critChanceCap, unit:GetUpgrade() * critChancePerUpgrade)

        if not buff then
            buff = unit:ApplyBuff(unit, {
                Stat = "CritChance",
                Value = newValue,
                Type = "Add",
                SourceText = "$" .. parameters.Passive
            })
        end

        if buff:GetValue() ~= newValue then
            buff:SetValue(newValue)
        end
    end))

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not enemy or not enemy.Alive then
            return
        end
        if damageInfo.AttackType ~= "Default" then
            return
        end
        if damageInfo.IsCrit then
            return
        end
        if markedEnemies[enemy] then
            return
        end
        if GeneralUtils:GetDictLength(markedEnemies) >= markedEnemiesCap then
            return
        end

        markedEnemies[enemy] = unit:ApplyStatusEffect(enemy, "HinataMark", { Duration = 99_999, IgnoreCooldown = true })
        local connection = enemy.Destroyed:Once(function()
            markedEnemies[enemy] = nil
        end)
        unit.Maid:Add(connection)
    end))

    maid:Add(unit.AttackStarted:Connect(function(attackName, attackType, attackInfo)
        if not attackInfo.IsCrit then
            return
        end
        if attackType ~= "Default" then
            return
        end

        local damage = unit:GetDamage() * damageMulti
        for enemy in markedEnemies do
            if not enemy.Alive then
                continue
            end
            unit:DamageEnemy(enemy, { Damage = damage, AttackType = "Extra" })
        end
        GeneralUtils:CleanUp(markedEnemies, true)
        table.clear(markedEnemies)
    end))

    maid:Add(markedEnemies)
end
