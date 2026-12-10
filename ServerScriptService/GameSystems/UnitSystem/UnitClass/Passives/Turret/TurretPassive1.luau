local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[

]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local damageMulti = parameters[1] and parameters[1] / 100 or 0.01

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if not damageInfo.Enemy or damageInfo.Enemy:IsBoss() then
            return
        end

        local enemyHealth = damageInfo.Enemy:GetMaxHealth()
        damageInfo.Damage += enemyHealth * damageMulti
    end))
end
