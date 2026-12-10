local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Waterfall - Passive 1

    Every {1} seconds:
    - Spawn a wave at the end of this unit's range that moves towards the spawn

    When this wave hits the enemies:
    - Apply $Knockback
    - Deals {2}% of this unit's current damage
]]

local function getHitboxSize(unit: UnitClass.Class): number
    local hitboxSize = unit:GetStat("HitboxSize")

    if typeof(hitboxSize) == "number" and hitboxSize > 0 then
        return hitboxSize
    end

    if typeof(hitboxSize) == "Vector3" then
        return math.max(hitboxSize.X, hitboxSize.Z) / 2
    end

    return 10
end

local function getPathDistance(
    unit: UnitClass.Class,
    mapId: string,
    pathIndex: number,
    waypoints: { Vector3 },
    cframe: CFrame
): number?
    local waypoint, progress = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, cframe)
    if not waypoint then
        return
    end

    return EnemyUtils:GetDistanceTraveled(mapId, pathIndex, math.max(waypoint - 1, 1), progress, false)
end

local function getWavePath(unit: UnitClass.Class): (number?, number?, number?)
    local origin = unit:GetCFrame()
    local range = tonumber(unit:GetStat("Range")) or 0
    if range <= 0 then
        return
    end

    local pathIndex = PassiveUtils:FindRelevantPathIndex(unit, origin, range * 2)
        or PassiveUtils:FindClosestPathIndex(unit, origin, range * 2)
    local mapId = unit:GetMapID()
    local waypoints = pathIndex and unit.MapClass:GetPath(pathIndex)

    if mapId and waypoints and next(waypoints) then
        local startCFrame = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, range, true)
        local endCFrame = EnemyUtils:FindClosestCFrameOnPath(waypoints, origin.Position, range, true)

        if startCFrame and endCFrame then
            local startDistance = getPathDistance(unit, mapId, pathIndex, waypoints, startCFrame)
            local endDistance = getPathDistance(unit, mapId, pathIndex, waypoints, endCFrame)

            if startDistance and endDistance then
                return pathIndex, math.max(startDistance, endDistance), math.min(startDistance, endDistance)
            end
        end
    end
end

local function damageEnemy(unit: UnitClass.Class, enemy: UnitClass.Enemy, damage: number)
    if not PassiveUtils:IsValidEnemy(enemy) then
        return
    end

    unit:DamageEnemy(enemy, {
        Damage = damage,
        AttackType = "Extra",
        SkillName = "Waterfall"
    })
end

local function spawnWaterWave(unit: UnitClass.Class, damageMulti: number, maid: Maid.Class)
    local mapId = unit:GetMapID()
    local pathIndex, startDistance, endDistance = getWavePath(unit)
    if not mapId or not pathIndex or not startDistance or not endDistance then
        return
    end

    local hitboxSize = getHitboxSize(unit)
    local distance = math.abs(startDistance - endDistance)
    local stepDistance = math.max(hitboxSize * 0.75, 1)
    local stepCount = math.max(math.ceil(distance / stepDistance), 1)
    local hitEnemies = {}
    local completed = false

    local thread = task.spawn(function()
        if not PassiveUtils:IsValidUnit(unit) then
            completed = true
            return
        end

        local startCFrame = EnemyUtils:GetCFrameFromProgress(mapId, pathIndex, startDistance)
        local endCFrame = EnemyUtils:GetCFrameFromProgress(mapId, pathIndex, endDistance)
        if not startCFrame or not endCFrame then
            completed = true
            return
        end

        for stepIndex = 0, stepCount do
            if not PassiveUtils:IsValidUnit(unit) then
                completed = true
                return
            end

            local alpha = stepIndex / stepCount
            local waveDistance = startDistance + (endDistance - startDistance) * alpha
            local waveCFrame = EnemyUtils:GetCFrameFromProgress(mapId, pathIndex, waveDistance)
            if not waveCFrame then
                continue
            end

            local enemies = PassiveUtils:GetEnemiesInRange(unit, {
                Range = hitboxSize,
                Origin = waveCFrame
            })
            local damage = unit:GetDamage() * damageMulti

            for _, enemy in enemies do
                if hitEnemies[enemy] then
                    continue
                end
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end

                hitEnemies[enemy] = true
                unit:ApplyStatusEffect(enemy, "Knockback", {})
                damageEnemy(unit, enemy, damage)
            end

            unit.MatchTimeManager:wait(0.08)
        end

        unit:GetSignal("HarribelWaterWaveEnded"):Fire(endCFrame)
        completed = true
    end)

    maid:Add(function()
        if completed then
            return
        end
        pcall(task.cancel, thread)
    end)
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = math.max(tonumber(parameters[1]) or 10, 0.1)
    local damageMulti = (tonumber(parameters[2]) or 100) / 100

    maid:Add(PassiveUtils:RunInterval(unit, interval, function()
        spawnWaterWave(unit, damageMulti, maid)
    end))
end
