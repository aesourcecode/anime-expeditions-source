local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When enemy inside this unit's range go below {1}% hp:
    - $FollowUp with attack 2 dealing {2}% current damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local healthThreshold = parameters[1] and parameters[1] / 100 or 0.01
    local followUpDamageMulti = parameters[2] and parameters[2] / 100 or 1
    local followUpName = "Skill2"

    local hitEnemies = {}
    local followup = nil

    local _unitName = unit:GetUnitName()
    local _attackDelays = unit:GetSkillDelays(nil, followUpName)

    local function performFollowUp(enemy: UnitClass.Enemy)
        if followup then
            return
        end

        local followUpDamage = unit:GetDamage() * followUpDamageMulti
        local attackInfo: UnitClass.AttackParams = {
            HitboxSize = 9,
            HitboxType = "Circle",

            Damage = followUpDamage,
            AttackType = "FollowUp",
            StatusEffects = { ["Dismember"] = {} }
        }

        -- Override hitbox type
        local cleanup = unit:SetOverridedStats({
            HitboxType = attackInfo.HitboxType,
            HitboxSize = attackInfo.HitboxSize
        })

        -- On follow-up finished
        followup = PassiveUtils:FollowUp(unit, followUpName, 1, attackInfo)
        followup.Stopped:Once(function()
            cleanup()
            cleanup = nil
            followup = nil
        end)
    end

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(newZone)

    maid:Add(PassiveUtils:RunInterval(unit, 1, function()
        if unit:IsAttacking() then
            return
        end
        for _, enemy in newZone.Inside do
            if enemy:GetRemainHealthPercent() > healthThreshold then
                continue
            end
            if hitEnemies[enemy] then
                continue
            end

            performFollowUp(enemy)
            hitEnemies[enemy] = true
        end
    end))
end
