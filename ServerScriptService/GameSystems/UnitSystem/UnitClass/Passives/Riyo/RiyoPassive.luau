local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Each consecutive attack on the same enemy increases damage dealt by {1}% (Capacity: {2}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageBuff = (parameters[1] and parameters[1] / 100) or 0.1
    local damageBuffCap = parameters[2] and parameters[2] / 100 or 0.3
    local hitData = {}

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        local enemy = damageInfo.Enemy
        if not enemy then
            return
        end

        local enemyId = enemy:GetId()
        if not hitData[enemyId] then
            enemy.Maid:Add(function()
                hitData[enemyId] = nil
            end)
        end

        local hits = hitData[enemyId] or 0
        hitData[enemyId] = hits + 1
    end))

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not enemy then
            return
        end

        local enemyId = enemy:GetId()
        local hits = hitData[enemyId] or 0
        local totalBuff = math.min(damageBuff * hits, damageBuffCap)

        if damageInfo.Damage and damageInfo.InitialDamage then
            damageInfo.Damage += damageInfo.InitialDamage * totalBuff
        end

        return damageInfo
    end))

    maid:Add(function()
        table.clear(hitData)
    end)
end
