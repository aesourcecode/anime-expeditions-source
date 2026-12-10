local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
    Tidal Wave - Ability 1

    On activation:
    - {1} waves appear at the end of her range

    When enemy is hit:
    - Apply $Knockback
    - Deals {2}% of this unit's current damage
    - A vapor cloud appears for {3} seconds
]]

local Ability = {}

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

local function damageEnemy(
    unit: UnitClass.Class,
    enemy: UnitClass.Enemy,
    damage: number,
    skillName: string,
    attackType: string
)
    if not PassiveUtils:IsValidEnemy(enemy) then
        return
    end

    unit:DamageEnemy(enemy, {
        Damage = damage,
        AttackType = attackType,
        SkillName = skillName
    })
end

local function spawnVaporCloud(
    unit: UnitClass.Class,
    cloudCFrame: CFrame,
    duration: number,
    damageMulti: number,
    abilityMaid: Maid.Class
)
    local hitboxSize = getHitboxSize(unit)
    if hitboxSize <= 0 then
        return
    end

    local cloudMaid = Maid.new()
    abilityMaid:Add(cloudMaid)

    local zone = ZoneClass.New({
        Owner = unit,
        CFrame = cloudCFrame,
        Size = hitboxSize,
        Name = "HarribelVaporCloud",
        Hidden = true
    })
    zone:ConnectTargets(unit.GameClass)
    cloudMaid:Add(zone)

    cloudMaid:Add(zone.Entered:Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        unit:ApplyStatusEffect(enemy, "Fire", {})
    end))

    cloudMaid:Add(PassiveUtils:RunInterval(unit, 1, function()
        local damage = unit:GetDamage() * damageMulti

        for _, enemy in zone.Inside do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:ApplyStatusEffect(enemy, "Fire", {})
            damageEnemy(unit, enemy, damage, "TidalWaveVaporCloud", "Zone")
        end
    end, unit.MatchTimeManager))

    cloudMaid:Add(unit.MatchTimeManager:Delay(duration, function()
        cloudMaid:Destroy()
    end))
end

local function spawnTidalWave(
    unit: UnitClass.Class,
    damageMulti: number,
    cloudDuration: number,
    cloudDamageMulti: number,
    initialDelay: number,
    abilityMaid: Maid.Class
): number
    local mapId = unit:GetMapID()
    local pathIndex, startDistance, endDistance = getWavePath(unit)
    if not mapId or not pathIndex or not startDistance or not endDistance then
        return 0
    end

    local hitboxSize = getHitboxSize(unit)
    local distance = math.abs(startDistance - endDistance)
    local stepDistance = math.max(hitboxSize * 0.75, 1)
    local stepCount = math.max(math.ceil(distance / stepDistance), 1)
    local travelTime = stepCount * 0.08
    local hitEnemies = {}
    local completed = false

    local thread = task.spawn(function()
        if initialDelay > 0 then
            unit.MatchTimeManager:wait(initialDelay)
        end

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

        unit:CastVFX({
            SkillName = "TidalWave",
            UnitAttackCFrame = startCFrame,
            TargetCFrame = endCFrame
        })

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
                damageEnemy(unit, enemy, damage, "TidalWave", "Ability")
                spawnVaporCloud(unit, enemy:GetCFrame(), cloudDuration, cloudDamageMulti, abilityMaid)
            end

            unit.MatchTimeManager:wait(0.08)
        end

        completed = true
    end)

    abilityMaid:Add(function()
        if completed then
            return
        end
        pcall(task.cancel, thread)
    end)

    return initialDelay + travelTime
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local parameters = parameters or {}
    local waveCount = math.max(math.floor(tonumber(parameters[1]) or 1), 1)
    local damageMulti = (tonumber(parameters[2]) or 100) / 100
    local cloudDuration = math.max(tonumber(parameters[3]) or 5, 0.1)
    local cloudDamageMulti = damageMulti
    local waveDuration = 0

    for waveIndex = 1, waveCount do
        local initialDelay = (waveIndex - 1) * 0.2
        local duration = spawnTidalWave(unit, damageMulti, cloudDuration, cloudDamageMulti, initialDelay, abilityMaid)
        waveDuration = math.max(waveDuration, duration)
    end

    abilityMaid:Add(unit.MatchTimeManager:Delay(waveDuration + cloudDuration + 0.1, function()
        abilityMaid:Destroy()
    end))
end

return Ability
