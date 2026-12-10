local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

local function getSpawnParams(unit: UnitClass.Class): {}
    local origin = unit:GetCFrame()
    local unitRange = unit:GetStat("Range")
    local _targetPriority = unit:GetTargetPriority()

    -- Path
    local pathIndex = PassiveUtils:FindRelevantPathIndex(unit, nil, unitRange * 2)
    if not pathIndex then
        warn("harribel ability wave: no path?? range=", unitRange)
        return
    end

    local waypoints = unit.MapClass:GetPath(pathIndex)
    print("harribel ability wave: got path", pathIndex, "waypoints=", waypoints and #waypoints)

    local positionOnPath: CFrame = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, unitRange, true)

    -- Return
    if not positionOnPath then
        warn("harribel ability wave: path ok but no spot on it. path=", pathIndex, "range=", unitRange)
        return
    end

    local dist = GeneralUtils:GetMagnitude(origin, positionOnPath, true)
    print("harribel ability wave: spawn dist", dist, "range", unitRange, "on edge?", dist >= unitRange)

    -- Find waypoint and progress
    local waypoint, progress = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, positionOnPath)

    waypoint = waypoint - 1
    waypoint = EnemyUtils:ReverseWaypointIndex(waypoints, waypoint)
    progress = EnemyUtils:ReversePathProgress(progress)

    print("harribel ability wave: params path=", pathIndex, "wp=", waypoint, "prog=", progress)

    return {
        PathIndex = pathIndex,
        WaypointIndex = waypoint,
        PathProgress = progress
    }
end

local Ability = {}

--[[
On activation:
- Summon {1} instances of $HarribelAbility1 at the end of this unit's range moving towards
  spawn

$HarribelAbility1 will:
- Apply $Rewind to enemies hit for {2} distance
- Deal {3}% of this unit's current damage
]]

-- Auto waits for a target instead of sending waves through an empty range
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return #unit:GetEnemiesInRange() > 0
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local waveCount = parameters[1] or 2
    local knockbackDistance = parameters[2] or 2
    local damageMultiplier = parameters[3] and parameters[3] / 100 or 0.1

    local rewindSpeed = Information.StatusEffects.Effects.Rewind
            and Information.StatusEffects.Effects.Rewind.RewindSpeed
        or 3
    local rewindDuration = knockbackDistance / rewindSpeed
    unit.AbilityWaves = {}

    abilityMaid:Add(task.spawn(function()
        for waveIndex = 1, waveCount do
            print("harribel ability wave: spawning", waveIndex, "/", waveCount)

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
                warn("harribel ability wave: SpawnSummon nil??")
                return
            end

            table.insert(unit.AbilityWaves, newSummon)
            abilityMaid:Add(newSummon)

            abilityMaid:Add(newSummon.Touched:Connect(function(enemy)
                local newEffect = unit:ApplyStatusEffect(enemy, "Rewind", { Duration = rewindDuration })
                if not newEffect then
                    return
                end
                abilityMaid:Add(newEffect)
            end))

            abilityMaid:Add(newSummon.Destroyed:Once(function()
                print("harribel ability wave: destroyed")

                if newSummon and next(newSummon) then
                    local summonCFrame = newSummon:GetCFrame()
                    abilityMaid:Add(task.defer(function()
                        unit:GetSignal("CreateVaporCloud"):Fire(summonCFrame)
                    end))
                end
                GeneralUtils:RemoveFromArray(unit.AbilityWaves)
            end))
            unit.MatchTimeManager:wait(0.5)
        end
    end))

    abilityMaid:Add(PassiveUtils:RunInterval(unit, 0.1, function()
        local activeSummons = unit.AbilityWaves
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
                print("harribel ability wave: killing out of range. mag=", mag, "range=", range)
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
    end, unit.MatchTimeManager))

    abilityMaid:Add(function()
        for i, v in unit.AbilityWaves do
            if v and next(v) then
                v:Destroy()
            end
        end
        table.clear(unit.AbilityWaves)
    end)
end

return Ability
