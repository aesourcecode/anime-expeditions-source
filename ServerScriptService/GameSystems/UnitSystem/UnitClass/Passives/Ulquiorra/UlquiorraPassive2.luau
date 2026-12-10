local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On $Attack:
- Also performs $UlquiorraEVO_Skill3 for {1}% of this unit’s damage, targeting the enemy
  in Last (Cooldown: {2}s)
- This attack ignores animation lock

When this unit hits an enemy outside its range with any attack:
- Inflict $Oppression for {3} seconds
- Enemies afflicted with $Oppression take {4}% more damage
]]

local SKILL_NAME = "Skill3"
local OPPRESSION_NAME = "Oppression"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local attackDamage = parameters[1] and parameters[1] / 100 or 1
    local attackCooldown = parameters[2] or 5
    local oppressionDuration = parameters[3] or 5
    local oppressionDamage = parameters[4] and parameters[4] / 100 or 0.1
    local lastAttackTime = -attackCooldown

    -- Potency lives on the effect's parameters so other sources (e.g. UlquiorraAbility1)
    -- can modify it. The damage amplification itself is owned by the Oppression status
    -- effect class.
    local function applyOppression(enemy: UnitClass.Enemy)
        local existing = enemy:GetStatusEffectByName(OPPRESSION_NAME)
        if existing and existing.Strengthen then
            -- Already oppressed (maybe by a weaker Ulquiorra): strengthen it to what this
            -- unit would apply. Done directly rather than through ApplyStatusEffect,
            -- which would print "Could not apply" on every hit. The hook is fired the
            -- same way ApplyStatusEffect fires it, so UlquiorraAbility1's empowerment is
            -- included
            local oppressionParameters = {
                EffectName = OPPRESSION_NAME,
                Duration = oppressionDuration,
                Potency = oppressionDamage
            }
            unit:FireHook("BeforeStatusEffectApplied", oppressionParameters, enemy)
            existing:Strengthen(oppressionParameters)
            return
        end

        unit:ApplyStatusEffect(enemy, OPPRESSION_NAME, {
            Duration = oppressionDuration,
            Potency = oppressionDamage
        })
    end

    local function clearHitboxIndicator()
        if not next(unit) or unit.IsDestroying then
            return
        end
        unit:SetHitboxIndicatorOverride(nil)
    end
    maid:Add(clearHitboxIndicator)

    maid:Add(unit.AttackStarted:Connect(function(_skillName, attackType)
        if attackType ~= "Default" then
            return
        end
        if unit.TimeManager.Time - lastAttackTime < attackCooldown then
            return
        end
        lastAttackTime = unit.TimeManager.Time

        local skillHitbox = PassiveUtils:GetSkillHitbox(unit, SKILL_NAME)
        local followUp = PassiveUtils:FollowUp(unit, SKILL_NAME, -1, {
            SkillName = SKILL_NAME,
            Damage = unit:GetDamage() * attackDamage,
            TargetingType = "Last",
            IgnoreAnimationLock = true,
            HitboxType = skillHitbox.HitboxType,
            HitboxSize = skillHitbox.HitboxSize,
            UlquiorraPassive2 = true -- lets UlquiorraPassive3 tell this follow-up apart from regular Skill3 attacks
        })

        -- The AOE indicator shows the follow-up's hitbox only while it fires (display
        -- only, his stats keep the current skill's)
        followUp.Started:Once(function()
            if not next(unit) or unit.IsDestroying then
                return
            end
            unit:SetHitboxIndicatorOverride(skillHitbox.HitboxType, skillHitbox.HitboxSize)
        end)
        followUp.Stopped:Once(clearHitboxIndicator)
    end :: UnitClass.AttackListener))

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if unit:IsEnemyInRange(enemy) then
            return
        end

        applyOppression(enemy)
    end))
end
