local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Deal {1}% more damage to bosses.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local dmgMulti = parameters[1] or 0.2

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if not damageInfo.Enemy:IsBoss() then
            return
        end
        damageInfo.Damage += damageInfo.InitialDamage * (dmgMulti / 100)
        return damageInfo
    end))
end
