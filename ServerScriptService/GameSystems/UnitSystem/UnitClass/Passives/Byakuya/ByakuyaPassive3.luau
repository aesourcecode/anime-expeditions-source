local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local ByakuyaKit = require(script.Parent.ByakuyaKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Enhances the damage boost from $ByakuyaPassive1 by an extra +{1}%:

This unit's $Attacks will now apply $Bleed for {2}% of this unit's damage. If an enemy hit
has a Movement-speed related Modifier:

- Damage taken from this passive's $Bleed is doubled
]]

-- Granted by $ByakuyaAbility1 (Full Release) rather than listed in the unit's base stats

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local brokenCodaBonus = parameters[1] and parameters[1] / 100 or 0
    local bleedScaling = parameters[2] and parameters[2] / 100 or 0

    maid:Add(unit:AddModifier(ByakuyaKit.Modifiers.BrokenCodaDamageBonus, brokenCodaBonus))

    -- Granted mid-match, so the upgrade stats don't list this Bleed for the unit view
    maid:Add(unit:ShowStatusEffect("Bleed", { Scaling = bleedScaling }))

    -- Default attacks run one at a time, so only the current attack's hits need
    -- remembering
    local currentAttackId = nil
    local bledThisAttack = setmetatable({}, { __mode = "k" })

    -- Its own lockout, so refreshing never touches other units' Bleed lockouts. Also how
    -- this passive finds its Bleed on an enemy, which survives the passive being rebuilt
    local cooldownId = "PrideBleed" .. tostring(unit.ID)

    local function findOwnBleed(enemy)
        for _, statusEffect in enemy.StatusEffects do
            if statusEffect.CooldownId == cooldownId and next(statusEffect) then
                return statusEffect
            end
        end
        return nil
    end

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if damageInfo.AttackType ~= "Default" then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        if damageInfo.AttackId ~= currentAttackId then
            currentAttackId = damageInfo.AttackId
            table.clear(bledThisAttack)
        end
        if bledThisAttack[enemy] then
            return
        end
        bledThisAttack[enemy] = true

        local scaling = unit:GetModifier(ByakuyaKit.Modifiers.PrideBleedScaling, "Latest") or bleedScaling
        if ByakuyaKit.HasMovespeedModifier(unit, enemy) then
            scaling *= 2
        end

        -- Each enemy keeps one Bleed from this passive, refreshed instead of stacked
        local previousBleed = findOwnBleed(enemy)
        local isRefresh = previousBleed ~= nil
        if isRefresh then
            if previousBleed.Cooldown then
                previousBleed:ResetCooldown()
            end
            previousBleed.ForceRemoved = true
            previousBleed:Destroy()
        end

        unit:ApplyStatusEffect(enemy, "Bleed", {
            Scaling = scaling,
            CanStack = false,
            CooldownId = cooldownId,
            -- A refresh replaces a Bleed that already counted toward the enemy's apply
            -- cap
            IgnoreApplyCount = isRefresh,
            CountTowardCap = not isRefresh
        })
    end))
end
