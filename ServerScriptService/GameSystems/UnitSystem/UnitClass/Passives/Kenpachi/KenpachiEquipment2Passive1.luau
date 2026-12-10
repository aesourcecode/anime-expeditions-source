local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Savage Rush EX
    - All $FollowUp Attacks apply $Dismember
    - Whenever an ally in this unit's range is stunned, this unit is also stunned
    - When this unit is stunned, immediately cleanse it and $FollowUp with Kenpachi_Skill4 dealing {1}% current damage

    Overrides KenpachiPassive2 and KenpachiPassive3 (sheet Overrides column).
]]

local FOLLOW_UP_SKILL = "Skill4"
-- Used when an ally's stun reports no duration.
local DEFAULT_SHARED_STUN_DURATION = 1

return function(unit: UnitClass.Class, parameters: { [any]: any }, maid: Maid.Class)
    local followUpDamageMulti = if parameters[1] then parameters[1] / 100 else 1.5

    -- All Follow-Up Attacks apply Dismember
    maid:Add(unit:BeforeDamageDealt(function(damageInfo: Types.DamageInfo): Types.DamageInfo?
        local info = damageInfo :: any
        if info.AttackType ~= "FollowUp" then
            return nil
        end

        info.StatusEffects = info.StatusEffects or {}
        info.StatusEffects["Dismember"] = info.StatusEffects["Dismember"] or {}
        return nil
    end))

    -- When this unit is stunned: cleanse and Follow-Up
    maid:Add(unit.Stunned:Connect(function()
        local hitbox = PassiveUtils:GetSkillHitbox(unit, FOLLOW_UP_SKILL)
        local attackParams = {
            SkillName = FOLLOW_UP_SKILL,
            Damage = unit:GetDamage() * followUpDamageMulti,
            HitboxSize = hitbox.HitboxSize,
            HitboxType = hitbox.HitboxType,
            StatusEffects = { ["Dismember"] = {} }
        }

        local info = unit:GetSkillDelays(nil, FOLLOW_UP_SKILL)
        unit:MakeStunImmune(info.TotalTime)

        maid:Add(task.defer(function()
            if unit:IsStunned() then
                unit:CleanseStun()
            end
        end))

        local cleanup: (() -> ())? = unit:SetOverridedStats({
            HitboxType = attackParams.HitboxType,
            HitboxSize = attackParams.HitboxSize
        })

        -- Stats panel / AOE indicator show Skill4 while this Follow-Up runs
        unit:SetShownSkill(FOLLOW_UP_SKILL, hitbox.HitboxType, hitbox.HitboxSize)

        local followUp = PassiveUtils:FollowUp(unit, FOLLOW_UP_SKILL, -1, attackParams :: UnitClass.AttackParams)
        followUp.Stopped:Once(function()
            if next(unit) and not unit.IsDestroying then
                unit:SetShownSkill(nil)
            end
            if cleanup then
                cleanup()
                cleanup = nil
            end
        end)
    end))

    -- Whenever an ally in range is stunned, this unit is also stunned
    local allyMaids = maid :: any
    local function onAllyEntered(otherUnit: UnitClass.Class)
        local allyMaid = Maid.new()
        allyMaids[otherUnit] = allyMaid

        allyMaid:Add(otherUnit.Stunned:Connect(function()
            local allyStun = otherUnit:IsStunned()
            local duration = if allyStun and allyStun.Duration then allyStun.Duration else DEFAULT_SHARED_STUN_DURATION
            local source = if allyStun then allyStun.Source else nil
            -- A stun this unit caused (e.g. its enhanced attack from $UnohanaPassive2)
            -- isn't shared back onto it
            if source == unit.ID then
                return
            end

            -- Deferred so the ally's own stun handlers finish first.
            allyMaid:Add(task.defer(function()
                if not PassiveUtils:IsValidUnit(unit) then
                    return
                end
                unit:Stun({ Duration = duration, Source = source } :: any)
            end))
        end))
    end
    local function onAllyLeft(otherUnit: UnitClass.Class)
        allyMaids[otherUnit] = nil
    end

    maid:Add(PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, onAllyEntered, onAllyLeft))
end
