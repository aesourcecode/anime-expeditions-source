local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Cursed Immortal does not deal or receive damage when passing through enemies.
    Spawn is based on current priority setting:
    - First, spawn at start of range
    - Closest, spawn at closest point to the path
    - Furthest, spawn at end of range
]]

local function getSpawnParams(unit: UnitClass.Class): ({}?, string?)
    local origin = unit:GetCFrame()
    local unitRange = unit:GetStat("Range")
    local _targetPriority = unit:GetTargetPriority()

    -- Path
    local pathIndex = PassiveUtils:FindRelevantPathIndex(unit, nil, unitRange * 2)
    if not pathIndex then
        return nil, "Unable to find path index"
    end

    local waypoints = unit.MapClass:GetPath(pathIndex)
    local positionOnPath: CFrame = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, unitRange, true)

    -- Return
    if not positionOnPath then
        return nil, "Unable to find position on path"
    end

    -- Find waypoint and progress
    local waypoint, progress = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, positionOnPath)

    waypoint = waypoint - 1
    waypoint = EnemyUtils:ReverseWaypointIndex(waypoints, waypoint)
    progress = EnemyUtils:ReversePathProgress(progress)

    return {
        PathIndex = pathIndex,
        WaypointIndex = waypoint,
        PathProgress = progress
    }
end

local function getSpeed(currentSPA: number)
    local baseSpeed = 2.4
    local baseSPA = 2.4

    if currentSPA <= 0 then
        return baseSpeed
    end

    local speed = baseSpeed * (baseSPA / currentSPA)
    return math.clamp(speed, 0.5, 10)
end

local function getSummonModelName(unit: UnitClass.Class)
    local unitData = unit:GetUnitData() or {}
    return unitData.Shiny and "ZerefShinySummon" or "ZerefSummon"
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local currentSummon: UnitClass.Enemy? = nil
    local lastSpawnWarning: string? = nil

    -- Stop attack loop
    unit:StopAttackLoop()

    -- Add effect
    unit:AddModelEffect("Ghost")

    -- Spawn summon
    maid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
        if currentSummon then
            local unitCFrame = unit:GetCFrame()
            local summonCFrame = currentSummon:GetCFrame()
            local magnitude = GeneralUtils:GetMagnitude(unitCFrame, summonCFrame, true)

            if magnitude > unit:GetStat("Range") then
                currentSummon:Destroy()
            else
                return
            end
        end

        local spawnParams, spawnWarning = getSpawnParams(unit)
        if spawnWarning ~= lastSpawnWarning then
            lastSpawnWarning = spawnWarning
            if spawnWarning then
                warn(spawnWarning)
            end
        end
        if not spawnParams then
            return
        end

        currentSummon = PassiveUtils:SpawnSummon(unit, {
            ModelName = getSummonModelName(unit),
            Name = "Cursed Immortal",
            Speed = getSpeed(unit:GetStat("SPA")),

            DeadEffect = "Emit",
            IgnoreHitDamage = true,
            HitDetectionDisabled = true,

            Damage = 0,
            Health = unit:GetStat("Damage"),

            PathIndex = spawnParams.PathIndex,
            WaypointIndex = spawnParams.WaypointIndex,
            PathProgress = spawnParams.PathProgress
        })

        if not currentSummon then
            return
        end
        unit:SetMetaValue("ZerefSummon", currentSummon)

        maid:Add(currentSummon)
        maid:Add(currentSummon.Destroyed:Connect(function()
            currentSummon = nil
            unit:SetMetaValue("ZerefSummon", nil)
        end))
    end))

    maid:Add(unit.StatsChanged:Connect(function()
        if not currentSummon then
            return
        end

        local summonHealth = currentSummon:GetHealth()
        local summonSpeed = currentSummon:GetCalculatedSpeed()

        local newDamage = unit:GetStat("Damage")
        local newSPA = unit:GetStat("SPA")
        local newSpeed = getSpeed(newSPA)

        if summonHealth ~= newDamage then
            currentSummon:SetMaxHealth(newDamage)
            currentSummon:SetHealth(newDamage)
        end

        if summonSpeed ~= newSpeed then
            currentSummon:SetSpeed(newSpeed)
        end
    end))
end
