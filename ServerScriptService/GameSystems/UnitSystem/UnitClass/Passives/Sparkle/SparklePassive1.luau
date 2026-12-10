local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    This unit has $SkillPoints
    Each attack:
    - Gain {1} $SkillPoint (Capacity: {2})
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local skillPointGain = parameters[1] or 1
    local SkillPointsCap = parameters[2] or 10

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Skill Points",
        MaxValue = SkillPointsCap,
        FillGradient = "KitsuneRed",
        Passive = parameters.Passive,
        Theme = "SkillPoints"
    })
    maid:Add(newCounter)

    -- moved points gain to passive 2
end
