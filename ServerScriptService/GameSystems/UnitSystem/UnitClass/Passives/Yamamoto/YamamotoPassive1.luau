local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When an enemy enters this unit's range:
- Apply $Fire

If the enemy has $Shield:
- Apply an additional stack of $Fire
- $Fire from this unit damage shield every tick
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local newZone = PassiveUtils:CreateZone(unit, {
        SizeMultiplier = 1,
        Color = Color3.new(0.952941, 0.396078, 0)
    })
    maid:Add(newZone)

    maid:Add(newZone.Entered:Connect(function(enemy: UnitClass.Enemy)
        unit:ApplyStatusEffect(enemy, "Fire")

        if enemy:GetShield() > 0 then
            unit:ApplyStatusEffect(enemy, "Fire", { DamageShield = true })
        end
    end))
end
