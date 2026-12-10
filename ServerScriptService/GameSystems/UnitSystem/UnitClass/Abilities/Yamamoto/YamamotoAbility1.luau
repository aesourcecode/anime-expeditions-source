local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
On activation:
- Deal {1}% of this unit's current damage to all enemies in range
- Deal an additional {2}% damage divided among all enemies in range
]]
local Ability = {}

-- Auto waits for a target instead of firing at an empty range
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return #unit:GetEnemiesInRange() > 0
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local additionalDamageMulti = parameters[2] and parameters[2] / 100 or 0.1
    local enemiesInRange = unit:GetEnemiesInRange()

    -- The split below divides by this count (inf damage on an empty range). A string
    -- result also refunds the cooldown
    if #enemiesInRange == 0 then
        return "No enemies in range!"
    end

    local mainDamage = unit:GetDamage() * damageMulti
    local additionalDamage = (unit:GetDamage() * additionalDamageMulti) / #enemiesInRange
    local abilityDamage = mainDamage + additionalDamage

    local attackParams: UnitClass.AttackParams = {
        Damage = abilityDamage,
        HitboxType = "Full",
        AttackType = "Nuke",
        IgnoreTarget = true
    }
    unit:StopAttack()
    unit:QueueAttack("Skill4", attackParams, -2)
    return
end

return Ability
