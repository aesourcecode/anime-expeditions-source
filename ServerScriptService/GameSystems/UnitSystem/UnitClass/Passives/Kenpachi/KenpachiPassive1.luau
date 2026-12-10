local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local IndicatorAppearance = require(ReplicatedStorage.Shared.UnitIndicatorAppearance)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    "When enemies enter {1}% of this unit's range
    - Take {2}% of this unit's current damage every second"

    "When enemies enter 20% of this unit's range
    - Take 10% of this unit's current damage every second"
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local sizeMulti = parameters[1] and parameters[1] / 100 or 1
    local damageMulti = parameters[2] and parameters[2] / 100 or 0.1
    local interval = parameters[3] or 1

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = "Demons Presence",
        SizeMultiplier = sizeMulti,
        Color = IndicatorAppearance.GetZoneColor(
            unit:GetEquipmentData(),
            "Demons Presence",
            Color3.new(0.952941, 0.745098, 0)
        )
    })
    maid:Add(newZone)

    -- Exposed so KenpachiEquipment2Passive2 can resize it during Berserk.
    unit.DemonsPresenceZone = newZone
    maid:Add(function()
        if unit.DemonsPresenceZone == newZone then
            unit.DemonsPresenceZone = nil
        end
    end)

    maid:Add(PassiveUtils:ZoneTickDamage(unit, newZone, {
        Interval = interval,
        DamageMulti = damageMulti
    }))
end
