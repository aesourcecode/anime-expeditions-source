local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Information = require(ReplicatedStorage.Shared.Information)

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On activation:

- Deal {1}% damage to all enemies in range
- Apply {2}% Damage $Burn to all enemies in range
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters, abilityMaid: Maid.Class)
    local parameters = parameters or {}
    local damageMulti = parameters[1] and parameters[1] / 100 or 1
    local burnDamageMulti = parameters[2] and parameters[2] / 100 or 1
    local damage = unit:GetDamage() * damageMulti
    local fireTicks = Information.StatusEffects.Effects.Fire and Information.StatusEffects.Effects.Fire.Ticks or 1

    for _, enemy in unit:GetEnemiesInRange() do
        if not PassiveUtils:IsValidEnemy(enemy) then
            continue
        end

        unit:DamageEnemy(enemy, {
            Damage = damage,
            AttackType = "Ability",
            SkillName = script.Name
        })
        unit:ApplyStatusEffect(enemy, "Fire", {
            Scaling = burnDamageMulti * fireTicks
        })
    end
end

return Ability
