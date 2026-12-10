local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Apply $Slow based on current attack:
    Explode - {1}%
    Blast Away - {2}%
    Twist - {3}%
    Crush - {4}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local slowScalings = {
        [1] = parameters[1] and parameters[1] / 100 or 0.1,
        [2] = parameters[2] and parameters[2] / 100,
        [3] = parameters[3] and parameters[3] / 100,
        [4] = parameters[4] and parameters[4] / 100
    }

    local function getSlowScaling()
        local skillIndex = unit:GetUpgradeAttackIndex()
        return slowScalings[skillIndex] or slowScalings[1]
    end

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local scaling = getSlowScaling()
        unit:ApplyStatusEffect(damageInfo.Enemy, "Slow", { SpeedScaling = scaling })
    end))
end
