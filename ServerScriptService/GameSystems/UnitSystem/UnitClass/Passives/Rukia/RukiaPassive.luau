local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Deal {1}% more damage to enemies below {2}% health.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local dmgMulti = (parameters[1] and parameters[1] / 100) or 0.2
    local healthThreshold = (parameters[2] and parameters[2] / 100) or 0.2

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local health = damageInfo.Enemy:GetHealth() or 1
        local maxHealth = damageInfo.Enemy:GetMaxHealth() or 1
        local percent = health / maxHealth

        if damageInfo.Damage and damageInfo.InitialDamage and percent <= healthThreshold then
            damageInfo.Damage += damageInfo.InitialDamage * dmgMulti
        end

        return damageInfo
    end))
end
