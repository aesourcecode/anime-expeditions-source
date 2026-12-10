local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When this unit is afflicted with a $StatusEffect:
    - Cleanses itself & perform $IchigoVasto_Skill4 for {1}% of its damage
    - This attack hits all enemies in range & applies $Stun for {2}s

    Cooldown: {3}s
]]

local SKILL_NAME = "Skill4"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 1
    local stunDuration = parameters[2] or 1
    local cooldown = parameters[3] or 10

    local lastBurstTime = -math.huge
    local pendingBurst: UnitClass.QueuedAttack? = nil

    -- // Burst The cleanse always happens; the burst only when off cooldown
    local function tryBurst()
        if pendingBurst then
            return
        end

        local now = unit.TimeManager.Time
        if now - lastBurstTime < cooldown then
            return
        end
        lastBurstTime = now

        pendingBurst = PassiveUtils:FollowUpNow(unit, SKILL_NAME, -1, {
            SkillName = SKILL_NAME,
            Damage = unit:GetDamage() * damageMulti,

            -- Everything in range, no target needed
            HitboxType = "Full",
            IgnoreTarget = true,

            StatusEffects = {
                Stun = { Duration = stunDuration }
            }
        })
        maid:Add(pendingBurst.Maid)

        -- A re-stun mid-swing would cancel the attack. Armed on start, not here: the
        -- burst may wait behind the current attack, and the window must cover the burst
        -- itself
        maid:Add(pendingBurst.Started:Once(function()
            local delays = unit:GetSkillDelays(nil, SKILL_NAME)
            unit:MakeStunImmune(delays.TotalTime)
        end))

        pendingBurst.Stopped:Once(function()
            pendingBurst = nil
        end)
    end

    -- // Stun Stun fires this signal before arming its timer; cleanse once it has
    -- returned
    maid:Add(unit.Stunned:Connect(function()
        maid:Add(task.defer(function()
            if unit:IsStunned() then
                unit:CleanseStun()
            end
            tryBurst()
        end))
    end))

    -- // Debuffs RemoveBuff detaches only this unit; a shared buff keeps affecting others
    maid:Add(unit.BuffReceived:Connect((function(buff)
        if not buff:IsDebuff() then
            return
        end

        maid:Add(task.defer(function()
            unit:RemoveBuff(buff)
            tryBurst()
        end))
    end) :: (UnitClass.Buff, UnitClass.Class) -> ()))
end
