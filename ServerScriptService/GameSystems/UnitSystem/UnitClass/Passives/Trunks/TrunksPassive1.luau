local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Every {1} $RegularAttacks:
    - Inflict enemies with $TrunksMark for {2} seconds

    $TrunksMark will:
    - Increase all $FollowUpAttack damage by {3}%
    - Apply a $Physical weakness at {4}%
]]

--[[
    When transformed
    - Decreases $TrunksPassive1 attacks required by {1}
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local attackInterval = parameters[1] or 5
    local markDuration = parameters[2] or 5
    local followUpDamageMulti = parameters[3] and parameters[3] / 100 or 1
    local weaknessMulti = parameters[4] and parameters[4] / 100 or 0.1

    local abilityParams = unit:GetAbilityParameters("TrunksAbility1")
    local abilityInterval = abilityParams[1] or 1

    -- // Create counter
    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attackInterval,
        FillGradient = "Blue",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    -- // Apply TrunksMark if counter maxed
    maid:Add(unit:BeforeAttackStarted(function(damageInfo)
        newCounter:Add(1)
        if not newCounter:IsMaxed() then
            return
        end

        newCounter:Empty()
        if damageInfo.StatusEffects then
            damageInfo.StatusEffects["TrunksMark"] =
                { Duration = markDuration, Cooldown = 0, CooldownId = "TrunksMark" }
        else
            damageInfo.StatusEffects =
                { ["TrunksMark"] = { Duration = markDuration, Cooldown = 0, CooldownId = "TrunksMark" } }
        end
    end))

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= "TrunksMark" then
            return
        end

        statusEffect.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end

            if damageInfo.AttackType == "FollowUp" then
                damageInfo.Damage += (damageInfo.Damage * followUpDamageMulti)
            end

            if damageInfo.Unit and damageInfo.Unit:GetArchetype() == "Physical" then
                damageInfo.Damage += (damageInfo.Damage * weaknessMulti)
            end
        end))
    end))

    maid:Add(unit.Transformed:Connect(function(transformation)
        if transformation then
            newCounter:SetMax(attackInterval - abilityInterval)
        else
            newCounter:SetMax(attackInterval)
        end
    end))
end
