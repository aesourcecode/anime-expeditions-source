local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When an enemy comes within {1}% of this unit's range:
    - Stun them for {2}s every second for {3} seconds.

    When an enemy comes within 50% of this unit's range:
    - Stun them for 0.5s every second for 2 seconds.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local sizeMulti = unit:GetPassiveValue(parameters, 1, true, 0.5)
    local staggerTime = unit:GetPassiveValue(parameters, 2, false, 0.5)
    local staggerDuration = unit:GetPassiveValue(parameters, 3, false, 2)

    local newZone = PassiveUtils:CreateZone(unit, {
        SizeMultiplier = sizeMulti,
        Name = "Plummet",
        Color = Color3.new(0.498039, 0.156863, 0.839216)
    })
    maid:Add(newZone)

    maid:Add(newZone.Entered:Connect(function(enemy)
        unit:ApplyStatusEffect(enemy, "Stagger", {
            Duration = staggerDuration,
            TickDuration = staggerTime
        })
    end))
end
