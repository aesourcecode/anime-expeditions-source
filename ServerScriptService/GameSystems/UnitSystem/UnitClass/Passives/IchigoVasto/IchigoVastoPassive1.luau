local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
    When an enemy leaves this unit’s range:
    - Instantly teleport to that enemy and perform $IchigoVasto_Skill1 for {1}% damage (Cooldown: {2}s)
    - Teleport back to original position

    Enemies hit by that attack that survive:
    - Apply {3}% $Slow for {4} seconds

    A $Boss is only struck while IchigoVastoPassive3 is inactive; otherwise that passive handles it
]]

local SKILL_NAME = "Skill1"

-- Where the strike originates relative to the enemy (+Z is behind an enemy facing -Z).
-- The unit never moves on the server: this only relocates the hitbox origin and the VFX
-- origin, and the client renders the visual teleport from it.
local LANDING_OFFSET = CFrame.new(0, 0, 2)

-- The zone polls at 10Hz. Ignore exits for a couple of polls after this unit relocates
-- (Mirage Step etc.) so its own movement never counts as an enemy leaving.
local RELOCATE_SUPPRESS_TIME = 0.25

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    -- Mirage clones inherit passives; only the real unit should chase
    if unit.IsMirage then
        return
    end

    local damageMulti = parameters[1] and parameters[1] / 100 or 1
    local cooldown = parameters[2] or 5
    local slowScaling = parameters[3] and parameters[3] / 100 or 0.3
    local slowDuration = parameters[4] or 3

    local lastStrikeTime = -math.huge
    local suppressExitsUntil = -math.huge
    local pendingStrike: UnitClass.QueuedAttack? = nil

    -- // Zone Hand-managed so it only ever moves on real relocations, never during a
    -- strike
    local zone = ZoneClass.New({
        Name = script.Name,
        Owner = unit,
        CFrame = unit:GetCFrame(),
        Size = unit:GetStat("Range"),
        Hidden = true
    })
    zone:ConnectTargets(gameClass)
    maid:Add(zone)

    maid:Add(unit.CFrameChanged:Connect(function(newCFrame)
        zone:SetProperty("CFrame", newCFrame)
        suppressExitsUntil = unit.TimeManager.Time + RELOCATE_SUPPRESS_TIME
    end))

    local lastRange = unit:GetStat("Range")
    maid:Add(unit.StatsChanged:Connect(function()
        local newRange = unit:GetStat("Range")
        if newRange == lastRange then
            return
        end

        lastRange = newRange
        zone:SetProperty("Size", newRange)
    end))

    -- // Strike
    local function canStrike(enemy: UnitClass.Enemy): boolean
        if pendingStrike then
            return false
        end
        if unit:IsStunned() then
            return false
        end
        -- Busy elsewhere, e.g. IchigoVastoPassive3's grab hides the model
        if unit:IsAttackLoopPaused() then
            return false
        end

        local now = unit.TimeManager.Time
        if now < suppressExitsUntil then
            return false
        end
        if now - lastStrikeTime < cooldown then
            return false
        end

        -- Exited also fires for enemies that died or despawned inside range
        if not PassiveUtils:IsValidEnemy(enemy) then
            return false
        end

        -- IchigoVastoPassive3 takes priority over bosses whenever it is active
        if enemy:IsBoss() and unit:HasPassive("IchigoVastoPassive3") then
            return false
        end
        if enemy:IsDeathPredicted() then
            return false
        end
        if enemy.Replica.Data.Finished then
            return false
        end
        return true
    end

    local function onEnemyLeft(enemy: UnitClass.Enemy)
        if not canStrike(enemy) then
            return
        end
        lastStrikeTime = unit.TimeManager.Time

        -- Queued, not interrupting: cutting the current attack would also cut Ability1's
        -- pin or Passive2's burst. Priority -1 runs it as soon as the current attack
        -- ends. The loop is deliberately not paused: a paused loop blocks any queued
        -- follow-up from finding a target
        pendingStrike = PassiveUtils:FollowUpNow(unit, SKILL_NAME, -1, {
            SkillName = SKILL_NAME,
            Damage = unit:GetDamage() * damageMulti,
            TargetId = enemy:GetId(),
            -- The landing spot is tied to this enemy; cancel rather than strike someone
            -- else from it
            StrictTarget = true,
            OriginCFrame = enemy:GetCFrame() * LANDING_OFFSET,
            IchigoVastoPassive1 = true -- lets the start hook below refresh the landing spot
        })
        maid:Add(pendingStrike.Maid)

        -- Fires on natural end, cancel, stun, or passive cleanup
        pendingStrike.Stopped:Once(function()
            pendingStrike = nil
        end)
    end

    maid:Add(zone.Exited:Connect(onEnemyLeft))

    -- The strike may wait behind the current attack while the enemy keeps walking, so
    -- land behind where the enemy is when it starts, not where it left range
    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        if not attackParams.IchigoVastoPassive1 then
            return
        end

        local enemy = unit:GetEnemyFromId(attackParams.TargetId)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        attackParams.OriginCFrame = enemy:GetCFrame() * LANDING_OFFSET
    end))

    -- // Survived -> Slow Only this passive performs Skill1 as a follow-up. Every tick
    -- re-hits the enemies caught at the start, so the final tick covers everything the
    -- strike hit.
    maid:Add(unit:AfterDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not enemy then
            return
        end

        if damageInfo.AttackType ~= "FollowUp" or damageInfo.SkillName ~= SKILL_NAME then
            return
        end
        if (damageInfo.Tick or 1) < (damageInfo.TotalTicks or 1) then
            return
        end

        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        unit:ApplyStatusEffect(enemy, "Slow", {
            SpeedScaling = slowScaling,
            Duration = slowDuration
        })
    end))
end
