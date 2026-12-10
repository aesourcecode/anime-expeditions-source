local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When this unit gets stunned:
    - Cleanse stun
    - Follow Up with attack 1 dealing 1% current damage
    - Follow-Up Attacks apply Dismembered to enemies
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local followUpDamageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local followUpName = "Skill1"

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if damageInfo.AttackType ~= "FollowUp" then
            return
        end

        damageInfo.StatusEffects = damageInfo.StatusEffects or {}
        damageInfo.StatusEffects["Dismember"] = damageInfo.StatusEffects["Dismember"] or {}
    end))

    maid:Add(unit.Stunned:Connect(function()
        local damage = unit:GetDamage() * followUpDamageMulti
        local attackParams = {
            Damage = damage,
            HitboxSize = 10,
            HitboxType = "Line",
            StatusEffects = { ["Dismember"] = {} }
        }

        local info = unit:GetSkillDelays(nil, followUpName)
        unit:MakeStunImmune(info.TotalTime)

        maid:Add(task.defer(function()
            if unit:IsStunned() then
                unit:CleanseStun()
            end
        end))

        local cleanup = unit:SetOverridedStats({
            HitboxType = attackParams.HitboxType,
            HitboxSize = attackParams.HitboxSize
        })

        local followup = PassiveUtils:FollowUp(unit, "Skill1", -1, attackParams)
        followup.Stopped:Once(function()
            cleanup()
            cleanup = nil
        end)
    end))
end
