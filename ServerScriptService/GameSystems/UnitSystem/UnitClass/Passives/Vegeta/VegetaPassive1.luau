local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When enemies leave this unit's range:
    - Take {1}% of this unit's current damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local damageMulti = parameters[1] and parameters[1] / 100 or 1

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(newZone)

    maid:Add(newZone.Exited:Connect(function(enemy: UnitClass.Enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        unit:DamageEnemy(enemy, {
            Damage = unit:GetDamage() * damageMulti,
            AttackType = "Extra"
        })
    end))
end
