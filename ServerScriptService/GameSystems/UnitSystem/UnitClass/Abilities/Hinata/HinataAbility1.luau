local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Full Map Nuke @ {1}x DMG
    Full Map Nuke @ 4x DMG
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {})
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 4
    local nukeDamage = unit:GetDamage() * damageMulti

    local attackParams: UnitClass.AttackParams = {
        Damage = nukeDamage,
        HitboxType = "Full",
        HitboxSize = 9_999,
        Range = 9_999,

        AttackType = "Nuke",
        IgnoreTarget = true
    }
    unit:QueueAttack("Ability", attackParams, -2)
end

return Ability
