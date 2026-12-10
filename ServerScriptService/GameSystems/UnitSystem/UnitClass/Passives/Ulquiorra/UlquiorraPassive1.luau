local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit ignores $Elemental Resistances.

On attack:

- Remove the enemy's ability to regenerate health
- Apply $Knockback at {1} distance
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local knockbackDistance = parameters[1] or 1

    -- Knocked back enemies walk backwards at RewindSpeed in real time, while effect
    -- durations run on game time, so the duration scales with game speed to always cover
    -- the distance
    local function getKnockbackDuration(enemy: UnitClass.Enemy): number
        local knockbackInfo = Information.StatusEffects.Effects.Knockback or {}
        local rewindSpeed = math.max(EnemyUtils:GetRewindSpeed(enemy.Replica.Data), knockbackInfo.RewindSpeed or 0)
        return knockbackDistance / rewindSpeed * unit.MatchTimeManager.Speed
    end

    -- Only ignores resistance added by game modifiers (Resistance, Mirror), not base
    -- resistance or weaknesses
    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        damageInfo.IgnoreResistanceModifier = true
    end))

    maid:Add(PassiveUtils:ConnectAttack(unit, nil, function(damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        if not enemy:GetAttribute("RegenDisabled") then
            enemy:SetAttribute("RegenDisabled", true)
        end

        unit:ApplyStatusEffect(enemy, "Knockback", {
            Duration = getKnockbackDuration(enemy)
        })
    end))
end
