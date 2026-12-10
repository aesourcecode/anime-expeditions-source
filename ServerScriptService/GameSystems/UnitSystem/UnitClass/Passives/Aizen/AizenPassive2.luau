local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[

When this unit is inflicted with a Stun or Debuff:
- Follow-up with Attack 1 for {1}% of this unit's damage on the source enemy, inflicting
  $Hypnosis (if the source is a unit: on this unit's target, else the strongest enemy in
  range)
- Stuns are reflected: this unit is not stunned and the source (enemy or unit) is stunned
  for the same duration instead
- $Hypnosis: Stays active for {2} seconds. On expiry, teleport enemy back to the original
  spot where they received $Hypnosis

Enemies inflicted with $Hypnosis will take {3}% more damage from $BleachCategory units.

Every {4}s:
- Inflict the {5} strongest enemies on the map with $Hypnosis

]]

local HYPNOSIS = "Hypnosis"
local SKILL_NAME = "Skill1"

-- Same "strongest" definition as Unit.GetStrongestEnemyInRange
-- (PassiveUtils:SortEnemyArrayByHealthShield ignores overhealth)
local function getEnemyScore(enemy: EnemyClass.Class): number
    local shield = enemy:GetShield() or 0
    local health = enemy:GetHealth() or 0
    local overhealth = enemy:GetOverhealth() or 0
    return shield + health + overhealth
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local reflectedDamagePercent: number = parameters[1] or 70
    local hypnosisDuration: number = parameters[2] or 5
    local damageTakenMulti: number = 1 + ((parameters[3] or 25) / 100)
    local interval: number = parameters[4] or 15
    local strongestCount: number = parameters[5] or 1

    -- AizenEquipmentPassive1 aliases this module, so script.Name is always this file's
    -- name
    local passiveName = parameters.Passive or script.Name

    -- Status effects are checked before applying so immune / capped / on-cooldown enemies
    -- are skipped quietly instead of printing "Could not apply status effect" every
    -- attempt
    local function tryApplyStatusEffect(enemy: EnemyClass.Class, effectName: string, effectParams: {}): boolean
        if not unit:CanApplyStatusEffect(enemy, effectName, effectParams) then
            return false
        end
        return unit:ApplyStatusEffect(enemy, effectName, effectParams) and true or false
    end

    -- // Hypnosis The only way this passive hypnotises an enemy. The Hypnosis class owns
    -- the Bleach amplification and the snap back; this just hands it the duration and
    -- multiplier. Returns true if the enemy is now hypnotised by this call.
    local function hypnotise(enemy: EnemyClass.Class): boolean
        if not PassiveUtils:IsValidEnemy(enemy) then
            return false
        end

        -- Already hypnotised, possibly by another source: make sure it amplifies like
        -- ours
        local existing = enemy:GetStatusEffectByName(HYPNOSIS)
        if existing and existing.RaiseBleachDamageMulti then
            existing:RaiseBleachDamageMulti(damageTakenMulti)
            return false
        end

        return tryApplyStatusEffect(enemy, HYPNOSIS, {
            Duration = hypnosisDuration,
            BleachDamageMulti = damageTakenMulti
        })
    end

    -- Already hypnotised enemies are left out before sorting so they never take a slot,
    -- and enemies that can't be hypnotised (immune / capped) don't either
    local function hypnotiseStrongest(count: number): number
        local candidates = {}
        for _, enemy in EnemyClass.GetAll(unit:GetGameID(), unit:GetMapID()) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            if enemy:HasStatusEffect(HYPNOSIS) then
                continue
            end
            table.insert(candidates, enemy)
        end

        table.sort(candidates, function(a, b)
            return getEnemyScore(a) > getEnemyScore(b)
        end)

        local applied = 0
        for _, enemy in candidates do
            if applied >= count then
                break
            end
            if hypnotise(enemy) then
                applied += 1
            end
        end

        return applied
    end

    -- // Follow-up Attack 1 on the source, wherever it is on the map. One pending
    -- follow-up per source
    local followUps: { [string]: UnitClass.QueuedAttack } = {}

    local function followUp(enemy: EnemyClass.Class): ()
        local enemyId = enemy:GetId()
        if followUps[enemyId] then
            return
        end

        local attack = PassiveUtils:FollowUpNow(unit, SKILL_NAME, -1, {
            SkillName = SKILL_NAME,
            Damage = unit:GetStat("Damage") * (reflectedDamagePercent / 100),
            TargetId = enemyId,
            -- The follow-up is for this enemy only; cancel rather than hit someone else
            StrictTarget = true,
            Range = 99_999,
            HitboxSize = 99_999,
            HitboxType = "Single"
        })
        followUps[enemyId] = attack
        maid:Add(attack.Maid)

        -- Hypnosis lands with the strike, once it actually starts
        attack.Maid:Add(attack.Started:Once(function()
            hypnotise(enemy)
        end))
        attack.Stopped:Once(function()
            followUps[enemyId] = nil
        end)
    end

    local function reflectStun(enemy: EnemyClass.Class, duration: number): ()
        tryApplyStatusEffect(enemy, "Stun", { Duration = duration })
    end

    -- Marked Reflected so a reflecting target (e.g. another of this passive) never
    -- bounces it back
    local function reflectStunOntoUnit(sourceUnit: UnitClass.Class, duration: number): ()
        sourceUnit:Stun({
            Duration = duration,
            Source = unit.ID,
            Reflected = true
        })
    end

    -- A unit source has no enemy of its own: follow up on this unit's target instead
    local function getTargetedEnemy(): EnemyClass.Class?
        local targetId = unit:GetTargetID()
        local target = targetId and unit:GetEnemyFromId(targetId)
        if PassiveUtils:IsValidEnemy(target) then
            return target
        end

        local strongest = unit:GetStrongestEnemyInRange()
        return if PassiveUtils:IsValidEnemy(strongest) then strongest else nil
    end

    local function getSourceUnit(sourceId: string): UnitClass.Class?
        if sourceId == unit.ID then
            return nil
        end

        local sourceUnit = unit.GameClass and unit.GameClass:GetGamePlayerUnits()[sourceId]
        if not sourceUnit or not next(sourceUnit) or sourceUnit.IsDestroying then
            return nil
        end
        return sourceUnit
    end

    -- Follow-ups are deferred and batched per source. Hooks below only veto
    -- synchronously: dealing damage inside another system's loop (Stunner,
    -- RetaliationCounter, Kaiju roar) could kill that enemy mid-iteration. One flush per
    -- frame also means a multi-stat debuff (Fear applies three) triggers a single
    -- follow-up.
    local pending: { [string]: { StunDuration: number? } } = {}
    local flushQueued = false

    local function flushFollowUps(): ()
        flushQueued = false

        local batch = pending
        pending = {}

        if not unit or not next(unit) then
            return
        end

        for sourceId, info in batch do
            -- Only ever set > 0: beforeStunApplied never queues an already vetoed stun
            local reflectDuration = info.StunDuration

            local enemy = unit:GetEnemyFromId(sourceId)
            if PassiveUtils:IsValidEnemy(enemy) then
                followUp(enemy)
                if reflectDuration then
                    reflectStun(enemy, reflectDuration)
                end
                continue
            end

            local sourceUnit = getSourceUnit(sourceId)
            if not sourceUnit then
                continue
            end

            local targetedEnemy = getTargetedEnemy()
            if targetedEnemy then
                followUp(targetedEnemy)
            end
            if reflectDuration then
                reflectStunOntoUnit(sourceUnit, reflectDuration)
            end
        end
    end

    local function queueFollowUp(sourceId: string?, stunDuration: number?): ()
        if not sourceId or sourceId == "Game" then
            return
        end

        local info = pending[sourceId] or {}
        if stunDuration then
            info.StunDuration = math.max(info.StunDuration or 0, stunDuration)
        end
        pending[sourceId] = info

        if flushQueued then
            return
        end
        flushQueued = true

        maid.FollowUpFlush = task.defer(flushFollowUps)
    end

    -- Debuffs: vetoed before the buff is wired (never applied, nothing to tear down),
    -- then follow-up.
    local function beforeBuffReceived(data: UnitClass.BuffReceiveData): ()
        if data.Canceled then
            return
        end
        if not data.IsDebuff then
            return
        end
        if not data.Source or data.Source == "Game" then
            return
        end

        data.Canceled = true
        data.CancelReason = passiveName
        queueFollowUp(data.Source)
    end

    -- Stuns: vetoed on this unit; the source is stunned for the same duration in the
    -- follow-up. Stuns without a source ("Game") are vetoed too, there's just nothing to
    -- reflect. An already reflected stun is vetoed and followed up, but never reflected
    -- again (no ping-pong).
    local function beforeStunApplied(stunData)
        local originalDuration = stunData.Duration or 1
        -- Already vetoed by another hook (e.g. a second copy of this passive)
        if originalDuration <= 0 then
            return
        end
        stunData.Duration = 0

        queueFollowUp(stunData.Source, if stunData.Reflected then nil else originalDuration)
    end

    maid:Add(unit:BeforeBuffReceived(beforeBuffReceived))
    maid:Add(unit:BeforeStunApplied(beforeStunApplied))

    -- // Periodic Keyed by the passive name: AizenEquipmentPassive1 aliases this module
    local newTimer = unit:GetTimer(passiveName, {
        Interval = interval,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        if hypnotiseStrongest(strongestCount) == 0 then
            -- Nothing to hypnotise yet: retry in about a second instead of a full
            -- interval
            newTimer:AddProgress(math.max(interval - 1, 0))
        end
    end))
end
