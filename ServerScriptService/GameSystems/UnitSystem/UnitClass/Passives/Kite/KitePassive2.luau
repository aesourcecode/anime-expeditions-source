local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When swapped to:
- Release a Full AoE attack
- Increase Damage by {1}%

On normal attack:
- Release a slash in a Cone that continues travelling beyond this unit's range
]]

-- Scythe
return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    maid:Add(unit:GetSignal("RollWeapon"):Connect(function(rolledWeapon)
        if rolledWeapon ~= "Scythe" then
            return
        end
        local transformationMaid: Maid.Class = unit.KiteTransformationMaid

        local resumed = false
        local function resumeAttackLoop()
            if resumed then
                return
            end
            resumed = true
            unit:ResumeAttackLoop()
        end

        transformationMaid:Add(unit:ApplyBuff(unit, {
            Value = parameters[1] and parameters[1] / 100 or 0.1,
            Stat = "Damage",
            Type = "Multiply",
            SourceText = "$" .. script.Name
        }))

        local thread = task.spawn(function()
            local skillDelays = unit:GetSkillDelays(nil, "Skill3")
            unit:StopAttack()
            unit:PauseAttackLoop()
            unit:CastVFX({ SkillName = "Skill3" })
            unit:SetIdleAnimation("kite scythe idle")

            unit.TimeManager:wait(skillDelays.TotalTime)
            resumeAttackLoop()

            local followUpInfo = {
                HitboxType = "Full",
                HitboxSize = unit:GetStat("Range"),
                IgnoreTarget = true
            }

            transformationMaid.Override = unit:SetOverridedBaseStats({
                HitboxType = followUpInfo.HitboxType,
                HitboxSize = followUpInfo.HitboxSize
            })

            local followUp = PassiveUtils:FollowUp(unit, "Skill2", -1, followUpInfo)
            followUp.Stopped:Wait()

            transformationMaid.Override = unit:SetOverridedBaseStats({ SkillName = "Skill1" })

            transformationMaid:Add(unit:BeforeAttackStarted(function(damageInfo)
                damageInfo.Range = unit:GetStat("Range") * 2
            end))
        end)

        transformationMaid:Add(thread)
        transformationMaid:Add(resumeAttackLoop)
        transformationMaid:Add(function()
            unit:ResetIdleAnimation()
        end)
    end))
end
