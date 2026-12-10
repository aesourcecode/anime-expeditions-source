local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds:
- Summon $HarribelPassive1 at the end of this unit's range moving towards spawn
  $HarribelPassive1 will:
- $Slow enemies hit by {2}%
- Deal {3}% of this unit's current damage
]]

local function getSpawnParams(unit: UnitClass.Class): {}
    local origin = unit:GetCFrame()
    local unitRange = unit:GetStat("Range")
    local _targetPriority = unit:GetTargetPriority()

    -- Path
    local pathIndex = PassiveUtils:FindRelevantPathIndex(unit, nil, unitRange * 2)
    if not pathIndex then
        warn("harribel wave: no path?? range=", unitRange)
        return
    end

    local waypoints = unit.MapClass:GetPath(pathIndex)
    local positionOnPath: CFrame = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, unitRange, true)

    -- Return
    if not positionOnPath then
        warn("harribel wave: found path but nowhere to put the wave on it. path=", pathIndex, "range=", unitRange)
        return
    end

    -- Find waypoint and progress
    local waypoint, progress = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, positionOnPath)
    print("harribel wave: got path", pathIndex, "waypoints=", waypoints and #waypoints)

    waypoint = waypoint - 1
    waypoint = EnemyUtils:ReverseWaypointIndex(waypoints, waypoint)
    progress = EnemyUtils:ReversePathProgress(progress)
    print("harribel wave: spawn params path=", pathIndex, "wp=", waypoint, "prog=", progress)

    return {
        PathIndex = pathIndex,
        WaypointIndex = waypoint,
        PathProgress = progress
    }
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local interval = parameters[1] or 1
    local slowMulti = parameters[2] and parameters[2] / 100 or 0.1
    local damageMultiplier = parameters[3] and parameters[3] / 100 or 0.1

    unit.ActiveWaves = {}

    local newTimer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Rare",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        print("harribel wave: tick, trying to spawn")

        local spawnParams = getSpawnParams(unit)
        if not spawnParams then
            return
        end

        local newSummon = PassiveUtils:SpawnSummon(unit, {
            ModelName = "HarribelWave",
            Name = "Wave",
            Speed = 10,

            DeadEffect = "Emit",
            IgnoreHitDamage = true,

            Damage = unit:GetStat("Damage") * damageMultiplier,
            Health = unit:GetStat("Damage") * damageMultiplier,

            PathIndex = spawnParams.PathIndex,
            WaypointIndex = spawnParams.WaypointIndex,
            PathProgress = spawnParams.PathProgress
        })
        if not newSummon then
            warn("harribel wave: SpawnSummon just returned nil idk")
            return
        end

        local spawnCf = newSummon:GetCFrame()
        print(
            "harribel wave: spawned ok. cf=",
            spawnCf,
            "pathIdx now=",
            newSummon.Replica and newSummon.Replica.Data.PathIndex
        )

        table.insert(unit.ActiveWaves, newSummon)
        maid:Add(newSummon)

        maid:Add(newSummon.Touched:Connect(function(enemy)
            local newEffect = unit:ApplyStatusEffect(enemy, "Slow", { SpeedScaling = slowMulti })
            if not newEffect then
                return
            end
            maid:Add(newEffect)
        end))

        maid:Add(newSummon.Destroyed:Once(function()
            if newSummon and next(newSummon) then
                local summonCFrame = newSummon:GetCFrame()
                maid:Add(task.defer(function()
                    unit:GetSignal("CreateVaporCloud"):Fire(summonCFrame)
                end))
            end
            GeneralUtils:RemoveFromArray(unit.ActiveWaves)
        end))
    end))

    maid:Add(PassiveUtils:RunInterval(unit, 0.1, function()
        local activeSummons = unit.ActiveWaves
        local unitCFrame = unit:GetCFrame()
        local range = unit:GetStat("Range")

        local toRemove = {}

        for _, summon in activeSummons do
            if not summon or not next(summon) then
                continue
            end
            local summonCFrame = summon:GetCFrame()

            local mag = GeneralUtils:GetMagnitude(unitCFrame, summonCFrame, true)

            if mag > range then
                print("harribel wave: killing cuz out of range. mag=", mag, "range=", range)
                table.insert(toRemove, summon)
            end
        end

        for _, summon in toRemove do
            local index = table.find(activeSummons, summon)
            if not index then
                continue
            end

            local summonClass = table.remove(activeSummons, index)
            if summonClass and next(summonClass) then
                summonClass:Destroy()
                summonClass = nil
            end
        end
    end, unit.MatchTimeManager)) -- Waves move on match time, so a stopped Harribel still culls them at her range

    maid:Add(function()
        for i, v in unit.ActiveWaves do
            if v and next(v) then
                v:Destroy()
            end
        end
        table.clear(unit.ActiveWaves)
    end)
end
