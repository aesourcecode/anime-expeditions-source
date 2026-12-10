local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local ByakuyaKit = require(script.Parent.ByakuyaKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[

This unit deals +{1}% more damage to enemies with Movespeed-related Modifiers.

When an enemy is inflicted with $HardCC, this unit will:
- $FollowUpAttack on that enemy with $Byakuya_Skill2 for {2}% of this unit's damage (Local
  Cooldown: {3}s)

]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class, followUpSkill: string?)
    local parameters = parameters or {}
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0
    local followUpDamage = parameters[2] and parameters[2] / 100 or 1
    local followUpCooldown = parameters[3] or 5
    local followUpSkill = followUpSkill or ByakuyaKit.Skills.PetalExecution
    local state = ByakuyaKit.GetState(unit)

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if not ByakuyaKit.HasMovespeedModifier(unit, enemy) then
            return
        end

        damageInfo.Damage *= 1 + ByakuyaKit.GetBrokenCodaDamageBonus(unit, damageIncrease)
    end))

    PassiveUtils:OnEnemyStatusEffect(unit, maid, { Tag = "HardCrowdControl" }, function(enemy)
        if not PassiveUtils:IsEnemyInRangeBounds(unit, enemy) then
            return
        end

        local cooldown = ByakuyaKit.GetBrokenCodaCooldown(unit, followUpCooldown)
        if unit.TimeManager.Time - state.LastBrokenCodaFollowUp < cooldown then
            return
        end

        PassiveUtils:QueueSkillFollowUp(unit, {
            SkillName = followUpSkill,
            Target = enemy,
            Damage = unit:GetDamage() * followUpDamage * ByakuyaKit.GetBrokenCodaMultiplier(unit),
            Priority = ByakuyaKit.FollowUpPriority.BrokenCoda,
            PendingKey = ByakuyaKit.BrokenCodaPendingKey,
            Maid = maid,
            -- A follow-up cancelled before it starts (enemy gone) doesn't spend the
            -- cooldown
            OnStarted = function()
                state.LastBrokenCodaFollowUp = unit.TimeManager.Time
            end
        })
    end)
end
