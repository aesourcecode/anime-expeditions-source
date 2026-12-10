local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
    When a $Boss leaves this unit’s range:
    - This unit stops attacking and becomes a $PathSummon, grabbing the $Boss and dragging them along the path back to the closest spot on the track near this unit’s position (Global Cooldown: {1}s)
    - The $Boss takes {2}% of this unit’s damage from the initial grab, guaranteed to crit
    - Every enemy hit by the $PathSummon takes {3}% of this unit’s damage

    Max application per $Boss: {4}
]]

-- Reverse-walk status effect (Information.StatusEffects.Drag: Reverse = true, RewindSpeed =
-- n). The engine walks the boss backwards along its own path and clients predict it
-- smoothly.
local DRAG_EFFECT = "Drag"

-- Match-wide cooldown, shared by every unit with this passive in the game
local GLOBAL_COOLDOWN_KEY = "IchigoVastoPassive3LastGrab"
local GRAB_ATTRIBUTE = "IchigoVastoPassive3Grabs"

local RELOCATE_SUPPRESS_TIME = 0.25
local ARRIVAL_CHECK_INTERVAL = 0.1
local ARRIVAL_TOLERANCE = 1

local function getSummonModelName(unit: UnitClass.Class): string
    if unit:IsShiny() then
        return "IchigoVastoShinySummon"
    end
    return "IchigoVastoSummon"
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    if unit.IsMirage then
        return
    end

    local globalCooldown = parameters[1] or 20
    local grabDamageMulti = parameters[2] and parameters[2] / 100 or 1
    local passDamageMulti = parameters[3] and parameters[3] / 100 or 0.5
    local maxGrabs = parameters[4] or 1

    -- Resolved per grab: effect info arrives from the sheet sync, which may land after
    -- placement
    local warnedMissingEffect = false
    local function getDragSpeed(): number?
        local dragInfo = Information.StatusEffects.Effects[DRAG_EFFECT]
        if not dragInfo then
            if not warnedMissingEffect then
                warnedMissingEffect = true
                warn(`{script.Name}: status effect "{DRAG_EFFECT}" is not defined, grabs skipped until it is`)
            end
            return
        end
        return dragInfo.RewindSpeed or 3
    end

    local suppressExitsUntil = -math.huge
    local activeGrab: Maid.Class? = nil

    -- // Zone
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

    -- // Path math Distances are measured along the boss's path from its start, so
    -- "behind" is a smaller number
    local function getBossDistance(boss: UnitClass.Enemy): number
        return EnemyUtils:GetDistanceTraveled(
            boss:GetMapID(),
            boss:GetPathIndex(),
            boss:GetWaypointIndex(),
            boss.PathProgress or 0,
            EnemyUtils:IsReversed(boss.Replica.Data)
        )
    end

    -- Closest point on the boss's path to this unit
    local function getDropDistance(boss: UnitClass.Enemy): number?
        local mapId = boss:GetMapID()
        local pathIndex = boss:GetPathIndex()
        local path = EnemyUtils:GetPath(mapId, pathIndex)
        if not path or #path < 2 then
            return
        end

        -- Returns the end waypoint of the closest segment and the progress along it
        local segmentEnd, segmentProgress = EnemyUtils:FindWaypointIndexFromCFrame(path, unit:GetCFrame())
        if not segmentEnd then
            return
        end

        return EnemyUtils:GetDistanceTraveled(mapId, pathIndex, segmentEnd - 1, segmentProgress, false)
    end

    -- // Follow-ups The grab still cuts the current attack (the model hides), so it waits
    -- out follow-ups instead: cutting Ability1's pin would leave the ally stunned for
    -- nothing
    local followUpRunning = false
    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        followUpRunning = (attackParams.AttackType or "Default") ~= "Default"
    end))
    -- Deferred so a follow-up queued behind the one that stopped gets to start first
    local retryWaitingBoss: () -> ()
    maid:Add(unit.AttackStopped:Connect(function()
        followUpRunning = false
        maid.RetryWaitingBoss = task.defer(function()
            retryWaitingBoss()
        end)
    end))

    local function hasPendingFollowUp(): boolean
        if followUpRunning then
            return true
        end

        -- The attack loop queues its own attacks without params
        for _, queue in unit.QueuedAttacks do
            for _, queuedAttack in queue do
                local attackParams = queuedAttack.AttackParams
                if attackParams and (attackParams.AttackType or "Default") ~= "Default" then
                    return true
                end
            end
        end
        return false
    end

    -- // Grab
    local function canGrab(boss: UnitClass.Enemy): boolean
        if activeGrab then
            return false
        end
        if unit:IsStunned() then
            return false
        end

        local now = unit.TimeManager.Time
        if now < suppressExitsUntil then
            return false
        end
        -- Shared across placements, so stamped and compared on match time
        local matchNow = unit.MatchTimeManager.Time
        if matchNow - (gameClass[GLOBAL_COOLDOWN_KEY] or -math.huge) < globalCooldown then
            return false
        end

        if not PassiveUtils:IsValidEnemy(boss) then
            return false
        end
        if not boss:IsBoss() then
            return false
        end
        if boss:IsDeathPredicted() then
            return false
        end
        if boss.Replica.Data.Finished then
            return false
        end
        if EnemyUtils:IsReversed(boss.Replica.Data) then
            return false
        end
        if (boss:GetAttribute(GRAB_ATTRIBUTE) or 0) >= maxGrabs then
            return false
        end
        return true
    end

    local function grab(boss: UnitClass.Enemy)
        local dragSpeed = getDragSpeed()
        if not dragSpeed then
            return
        end

        local dropDistance = getDropDistance(boss)
        if not dropDistance then
            return
        end

        local dragDistance = getBossDistance(boss) - dropDistance
        if dragDistance <= ARRIVAL_TOLERANCE then
            return
        end

        gameClass[GLOBAL_COOLDOWN_KEY] = unit.MatchTimeManager.Time
        boss:SetAttribute(GRAB_ATTRIBUTE, (boss:GetAttribute(GRAB_ATTRIBUTE) or 0) + 1)

        -- Everything about this grab lives in one maid; destroying it is the single exit
        -- path
        local grabMaid = Maid.new()
        activeGrab = grabMaid
        maid.ActiveGrab = grabMaid

        unit:StopAttack()
        unit:PauseAttackLoop()
        unit:HideModel()

        grabMaid:Add(function()
            activeGrab = nil
            unit:ShowModel()
            unit:ResumeAttackLoop()
            suppressExitsUntil = unit.TimeManager.Time + RELOCATE_SUPPRESS_TIME
        end)

        -- Initial hit, guaranteed crit. CalculateCrit leaves a preset IsCrit alone, so
        -- scale here
        unit:DamageEnemy(boss, {
            Damage = unit:GetCritDamage(unit:GetDamage() * grabDamageMulti),
            IsCrit = true,
            AttackType = "Extra",
            SkillName = script.Name
        })
        if not PassiveUtils:IsValidEnemy(boss) then
            grabMaid:Destroy()
            return
        end

        -- Escort: walks the boss's path in reverse from its position. Reverse walking
        -- ignores game speed while summons scale with it, so divide to keep them side by
        -- side
        local gameSpeed = math.max(unit.MatchTimeManager.Speed or 1, 0.01)
        local hitEnemies = {}
        local summon = PassiveUtils:SpawnSummonOnEnemy(unit, boss, {
            Name = unit:GetDisplayName() or "Default",
            ModelName = getSummonModelName(unit),
            Speed = dragSpeed / gameSpeed,

            Damage = 0,
            Health = math.huge,
            IgnoreHitDamage = true,
            BypassPause = true
        })
        if summon then
            grabMaid:Add(summon)
            grabMaid:Add(summon.Touched:Connect(function(enemy)
                if enemy == boss or hitEnemies[enemy] then
                    return
                end
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end
                hitEnemies[enemy] = true

                unit:DamageEnemy(enemy, {
                    Damage = unit:GetDamage() * passDamageMulti,
                    AttackType = "Extra",
                    SkillName = script.Name
                })
            end))
        end

        -- Pull. No expiry: arrival is measured by distance, since reverse walking ignores
        -- game speed while effect durations follow it
        local dragEffect = unit:ApplyStatusEffect(boss, DRAG_EFFECT, {
            Duration = 999_999,
            IgnoreDuration = true,
            Cooldown = 0,
            IgnoreCooldown = true,
            IgnoreApplyCount = true
        })
        if not dragEffect then
            grabMaid:Destroy()
            return
        end
        grabMaid:Add(function()
            if PassiveUtils:CanDestroy(dragEffect) then
                dragEffect:Destroy()
            end
        end)

        -- Exits: arrival, boss gone, unit stunned, safety timeout
        grabMaid:Add(PassiveUtils:RunInterval(unit, ARRIVAL_CHECK_INTERVAL, function()
            if not PassiveUtils:IsValidEnemy(boss) then
                grabMaid:Destroy()
                return
            end
            if getBossDistance(boss) <= dropDistance + ARRIVAL_TOLERANCE then
                grabMaid:Destroy()
            end
        end, unit.MatchTimeManager))

        grabMaid:Add(boss.Destroyed:Once(function()
            grabMaid:Destroy()
        end))
        grabMaid:Add(unit.Stunned:Connect(function()
            -- Higher Than The Moon cleanses after Stun finishes arming its timer.
            grabMaid.StunCheck = task.delay(0, function()
                if activeGrab == grabMaid and unit:IsStunned() then
                    grabMaid:Destroy()
                end
            end)
        end))
        -- The drag walks in real time, so the game-time timeout scales with game speed
        grabMaid:Add(unit.MatchTimeManager:Delay(((dragDistance / dragSpeed) * 1.5 + 1) * gameSpeed, function()
            grabMaid:Destroy()
        end))
    end

    -- A boss that left while a follow-up was pending. Exited only fires once per exit, so
    -- it's remembered and grabbed once the follow-ups clear instead of being dropped
    local waitingBoss: UnitClass.Enemy? = nil

    local function tryGrab(boss: UnitClass.Enemy)
        if hasPendingFollowUp() then
            waitingBoss = boss
            return
        end
        if not canGrab(boss) then
            return
        end
        grab(boss)
    end

    retryWaitingBoss = function()
        local boss = waitingBoss
        if not boss then
            return
        end
        if hasPendingFollowUp() then
            return
        end
        waitingBoss = nil

        -- Walked back into range meanwhile: Exited fires again when it leaves
        if not PassiveUtils:IsValidEnemy(boss) or unit:IsEnemyInRange(boss) then
            return
        end
        tryGrab(boss)
    end

    maid:Add(zone.Exited:Connect(tryGrab))
end
