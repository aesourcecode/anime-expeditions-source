local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When swapped to:
- Continuously shoot in a Line for {1} seconds
- Apply $Bleed
- Decrease SPA by {2}%

On normal attack:
- Release a Line AoE attack
- Apply $Bleed
]]

-- Rifle
return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local beamDuration = parameters[1] or 5

    maid:Add(unit:GetSignal("RollWeapon"):Connect(function(rolledWeapon)
        if rolledWeapon ~= "Rifle" then
            return
        end
        local transformationMaid: Maid.Class = unit.KiteTransformationMaid

        transformationMaid.Override = unit:SetOverridedBaseStats({
            SkillName = "Skill5",
            HitboxType = "Line",
            HitboxSize = 10
        })

        local resumed = false
        local function resumeAttackLoop()
            if resumed then
                return
            end
            resumed = true
            unit:ResumeAttackLoop()
        end

        transformationMaid:Add(unit:ApplyBuff(unit, {
            Value = parameters[2] and -(parameters[2] / 100) or -0.1,
            Stat = "SPA",
            Type = "Multiply",
            SourceText = "$" .. script.Name
        }))

        local thread = task.spawn(function()
            local castDelays = unit:GetSkillDelays(nil, "Skill6")
            unit:StopAttack()
            unit:PauseAttackLoop()
            unit:CastVFX({ SkillName = "Skill6" })
            unit:SetIdleAnimation("kite gun idle")

            unit.TimeManager:wait(castDelays.TotalTime)
            resumeAttackLoop()

            local skillDelays = unit:GetSkillDelays(nil, "Skill4")
            local followUpInfo = {
                HitboxType = "Line",
                HitboxSize = 15,
                IgnoreCachedHitbox = true,
                Damage = unit:GetDamage() * skillDelays.Ticks
            }

            local followUp = PassiveUtils:FollowUp(unit, "Skill4", -1, followUpInfo)
            followUp.Stopped:Wait()
        end)

        transformationMaid:Add(thread)
        transformationMaid:Add(resumeAttackLoop)
        transformationMaid:Add(function()
            unit:ResetIdleAnimation()
        end)

        transformationMaid:Add(unit:BeforeAttackStarted(function(damageInfo)
            if damageInfo.StatusEffects then
                damageInfo.StatusEffects["Bleed"] = {}
            else
                damageInfo.StatusEffects = { ["Bleed"] = {} }
            end
        end))
    end))
end
