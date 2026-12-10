local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
    On activation:
    - Summon $DivineSpirit
    - $Stun this unit for {1} seconds
    - $DivineSpirit's damage will be equal to {2}% of this unit's current damage
    - $DivineSpirit's damage will increase per takedown by {3}% (Capacity: {4}%)

    $DivineSpirit will instantly move to the nearest enemy every {5} seconds and apply $Stun
    $DivineSpirit cannot despawn, be killed or stunned.
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local stunDuration = parameters[1] or 5
    local damageDerivation = parameters[2] and parameters[2] / 100 or 1

    local mahoraga = PassiveUtils:SpawnClone(unit, {
        UnitName = "MegumiMahoraga",
        Offset = CFrame.new(0, 1.5, 5),
        Unupgradeable = true,
        Unsellable = true,

        CanRoam = true,
        SkinDisabled = true,
        AccessoryDisabled = true,

        PassivesDisabled = true,
        AbilitiesDisabled = true,

        BaseStatDerivations = { Damage = damageDerivation }
    })
    mahoraga:SetAttribute("StatusEffectImmune", true)
    mahoraga:AddPassive("MahoragaPassive1", true)

    -- abilityMaid:Add(mahoraga)
    mahoraga.Maid:Add(cooldown)

    -- // Stun megumi
    unit:Stun({ Duration = stunDuration })
end

return Ability
