local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Attack:
    - Apply $Illusion for {1} seconds
    - $Illusion can only be applied to an enemy {2} times
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local duration = parameters[1] or 5
    local capacity = parameters[2] or 3

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local statusEffect = unit:ApplyStatusEffect(enemy, "Illusion", { Duration = duration })

        if statusEffect then
            maid:Add(statusEffect)
        end
    end))
end
