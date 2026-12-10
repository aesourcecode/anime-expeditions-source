local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local Animations = Assets:WaitForChild("Animations")
local EnemyAnimations = Animations:WaitForChild("EnemyAnimations")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))

local EnemyUtils = {}

-- Cached stuff
local cachedCFrames = {}
local cachedPathLength = {}
local cachedSegmentLength = {}
-- Prefix distances are tied to the resolved path and cleared with its map.
local cachedPathPrefixLength = {}
local nodeVisualizerCache = {}
local _isClient = RunService:IsClient()
local _isServer = RunService:IsServer()

local function createNodeVisualizer(id)
    if not nodeVisualizerCache[id] then
        local part = Instance.new("Part", game.Workspace.Map)
        part.Size = Vector3.new(1, 1, 1)
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.Color = Color3.new(1, 0.968627, 0)
        part.Material = Enum.Material.Neon
        nodeVisualizerCache[id] = part
    end
    return nodeVisualizerCache[id]
end

function EnemyUtils:GetCacheValue(cache: {}, mapId: string, ...: any)
    if cache[mapId] then
        local keys = { ... }
        local cacheId = table.concat(keys, "_")
        return cache[mapId][cacheId]
    end
    return
end

function EnemyUtils:SetCacheValue(cache: {}, mapId: string, ...: any)
    local keys = { ... }
    local value = table.remove(keys, #keys)
    local cacheId = table.concat(keys, "_")

    if not cache[mapId] then
        cache[mapId] = {}
    end

    cache[mapId][cacheId] = value
end

function EnemyUtils:ClearMapCachedValues(mapId: string)
    cachedCFrames[mapId] = nil
    cachedPathLength[mapId] = nil
    cachedSegmentLength[mapId] = nil
    cachedPathPrefixLength[mapId] = nil
end

function EnemyUtils:GetPath(mapId: string, pathIndex: number | string)
    local mapReplica = Nodes.GET_MAP_REPLICA:InvokeSelf(mapId)

    if typeof(pathIndex) == "number" then
        local isReverse = pathIndex < 0
        pathIndex = math.abs(pathIndex)

        local paths = isReverse and mapReplica.Data.ReversePaths or mapReplica.Data.Paths
        return paths[pathIndex] or paths[tostring(pathIndex)]
    end

    if typeof(pathIndex) == "string" then
        local isReverse = string.find(pathIndex, "REVERSE_")
        local pathName = string.gsub(pathIndex, "REVERSE_", "")

        local paths = isReverse and mapReplica.Data.ReversePaths or mapReplica.Data.Paths
        return paths[pathName] or paths[tostring(pathName)]
    end
end

function EnemyUtils:GetClosestPathIndex(paths: { [any]: { Vector3 } }, origin: Vector3): number
    local waypointDict = {}

    for pathIndex, waypoints in paths do
        for _, position in waypoints do
            waypointDict[position] = pathIndex
        end
    end

    local closestPosition, closestMagnitude = nil, math.huge
    for position, pathIndex in waypointDict do
        local delta = origin - position
        local magnitude = delta.Magnitude

        if magnitude < closestMagnitude then
            closestPosition, closestMagnitude = position, magnitude
        end
    end

    return waypointDict[closestPosition]
end

function EnemyUtils:GetClosestPositionOnPath(
    waypoints: { [number]: Vector3 },
    origin: Vector3,
    includeList: {},
    excludeList: {}
): CFrame?
    local closestPosition, closestMagnitude, height = nil, math.huge, nil

    for i = 1, #waypoints - 1 do
        local p0 = waypoints[i]
        local p1 = waypoints[i + 1]

        local xy0 = Vector3.new(p0.X, 0, p0.Z)
        local xy1 = Vector3.new(p1.X, 0, p1.Z)

        local delta = xy1 - xy0
        local ray = Ray.new(xy0, delta)

        local closest = ray:ClosestPoint(origin)
        if (closest - xy0).Magnitude > delta.Magnitude then
            continue
        end

        local rayMagnitude = (closest - origin).Magnitude
        if rayMagnitude < closestMagnitude then
            closestPosition, closestMagnitude, height = closest, rayMagnitude, math.max(p0.Y, p1.Y)
        end
    end
    if closestPosition then
        return Utils:GetPositionOnGround(
            Vector3.new(closestPosition.X, height, closestPosition.Z),
            includeList,
            excludeList
        )
    end
    return nil
end

function EnemyUtils:FindClosestWaypointIndex(waypoints: { [number]: Vector3 }, origin: Vector3): number?
    local closest = nil
    local closestMag = math.huge

    for index, waypoint in waypoints do
        local mag = Utils:GetMagnitude(origin, waypoint, true)
        if mag < closestMag then
            closest, closestMag = index, mag
        end
    end

    return closest
end

function EnemyUtils:FindClosestWaypointIndexInRange(
    waypoints: { [number]: Vector3 },
    origin: Vector3,
    range: number
): Vector3?
    local closest = nil
    local closestMag = math.huge

    for index, waypoint in waypoints do
        local mag = Utils:GetMagnitude(origin, waypoint, true)
        if mag > range then
            continue
        end
        if mag < closestMag then
            closest, closestMag = waypoint, mag
        end
    end

    return closest
end

function EnemyUtils:sphereLineIntersectionsU(
    sphereCenter: Vector3,
    sphereRadius: number,
    lineP1: Vector3,
    lineP2: Vector3
): (number?, number?)
    local d = lineP2 - lineP1
    local f = lineP1 - sphereCenter

    local a = d:Dot(d)
    local b = 2 * f:Dot(d)
    local c = f:Dot(f) - sphereRadius * sphereRadius

    local radicand = b * b - 4 * a * c
    if radicand < 0 then
        return nil, nil
    end

    local sqrtD = math.sqrt(radicand)
    local t1 = (-b - sqrtD) / (2 * a)
    local t2 = (-b + sqrtD) / (2 * a)
    return t1, t2
end

function EnemyUtils:GetPathProgressFromPath(
    path: { [number]: Vector3 },
    waypointIndex: number,
    position: Vector3
): number
    if not path or #path == 0 then
        return 0
    end

    if #path == 1 then
        return 0
    end

    local segmentIndex = math.clamp(waypointIndex, 1, #path - 1)
    local a = path[segmentIndex]
    local b = path[segmentIndex + 1]
    if not a or not b then
        return 1
    end

    local ab = b - a
    local segmentLengthSq = ab:Dot(ab)
    if segmentLengthSq <= 0 then
        return 1
    end

    -- Progress along waypointIndex -> waypointIndex + 1 (0..1), using nearest point
    -- projection.
    local t = (position - a):Dot(ab) / segmentLengthSq
    return math.clamp(t, 0, 1)
end

function EnemyUtils:GetRemainingPathDistance(
    currentPosition: Vector3,
    mapId: string,
    pathIndex: number,
    currentWaypoint: number,
    enemyId: string
): number
    local pathLength = EnemyUtils:GetPathLength(mapId, pathIndex)
    if not pathLength then
        return math.huge
    end

    local traveled = EnemyUtils:GetTotalPathProgress(currentPosition, mapId, pathIndex, currentWaypoint, enemyId)
    return math.max(pathLength - traveled, 0)
end

-- function EnemyUtils:GetPathProgressFromPath(path: { [number]: Vector3 }, waypointIndex:
-- number, position: Vector3): (number, number) if not path or #path == 0 then return
-- waypointIndex, 0 end

--  if #path == 1 then return 1, 0 end

--  local function projectOntoSegment(segmentIndex: number): (number?, number?) local a =
--  path[segmentIndex] local b = path[segmentIndex + 1] if not a or not b then return end

--      local ab = b - a
--      local segmentLengthSq = ab:Dot(ab)
--      if segmentLengthSq <= 0 then return end

--      local t = math.clamp((position - a):Dot(ab) / segmentLengthSq, 0, 1)
--      local closestPoint = a + ab * t
--      local distanceSq = (position - closestPoint):Dot(position - closestPoint)
--      return t, distanceSq
--  end

--  local bestSegmentIndex = math.clamp(waypointIndex, 1, #path - 1) local bestT,
--  bestDistanceSq = projectOntoSegment(bestSegmentIndex)

--  local incomingSegmentIndex = waypointIndex - 1 if incomingSegmentIndex >= 1 then local
--  t, distanceSq = projectOntoSegment(incomingSegmentIndex) if t and (not bestDistanceSq
--  or distanceSq < bestDistanceSq) then bestSegmentIndex, bestT, bestDistanceSq =
--  incomingSegmentIndex, t, distanceSq end end

--  if not bestT then return math.clamp(waypointIndex, 1, #path - 1), 1 end

--  return bestSegmentIndex, bestT end

function EnemyUtils:FindClosestCFrameOnPath(
    waypoints: { [number]: Vector3 },
    origin: Vector3,
    radius: number,
    clamp: boolean?
): CFrame?
    if clamp then
        local firstWaypoint = waypoints[1]
        if (firstWaypoint - origin).Magnitude <= radius then
            local ground = Utils:GetPositionOnGround(firstWaypoint)
            return CFrame.new(ground)
        end
    end

    local bestPoint = nil

    for i = 1, #waypoints - 1 do
        local p0 = waypoints[i]
        local p1 = waypoints[i + 1]

        local dist0 = (p0 - origin).Magnitude
        local dist1 = (p1 - origin).Magnitude

        if dist0 <= radius and dist1 <= radius then
            bestPoint = p0
            break
        end

        local t1, t2 = EnemyUtils:sphereLineIntersectionsU(origin, radius, p0, p1)
        if t1 then
            local t = nil

            if t1 >= 0 and t1 <= 1 then
                t = t1
            elseif t2 >= 0 and t2 <= 1 then
                t = t2
            end

            if t then
                local point = p0 + (p1 - p0) * t
                bestPoint = point
                break
            end
        end
    end

    if not bestPoint then
        for i = 1, #waypoints do
            if (waypoints[i] - origin).Magnitude <= radius then
                bestPoint = waypoints[i]
                break
            end
        end
    end

    if not bestPoint then
        return nil
    end

    local pointGround = Utils:GetPositionOnGround(bestPoint)
    local lookAt = Utils:GetPositionOnGround(waypoints[1])
    local flatTarget = Vector3.new(lookAt.X, pointGround.Y, lookAt.Z)

    return CFrame.lookAt(pointGround, flatTarget)
end

function EnemyUtils:FindFurthestCFrameOnPath(
    waypoints: { [number]: Vector3 },
    origin: Vector3,
    radius: number,
    clamp: boolean?
): CFrame?
    if clamp then
        local lastWaypoint = waypoints[#waypoints]
        if (lastWaypoint - origin).Magnitude <= radius then
            return CFrame.new(lastWaypoint)
        end
    end

    local bestPoint = nil

    for i = #waypoints, 2, -1 do
        local p0 = waypoints[i]
        local p1 = waypoints[i - 1]

        local dist0 = (p0 - origin).Magnitude
        local dist1 = (p1 - origin).Magnitude

        if dist0 <= radius and dist1 <= radius then
            bestPoint = p0
            break
        end

        local t1, t2 = EnemyUtils:sphereLineIntersectionsU(origin, radius, p0, p1)
        if t1 then
            local t = nil

            if t1 >= 0 and t1 <= 1 then
                t = t1
            end
            if t2 >= 0 and t2 <= 1 then
                t = (t and math.max(t, t2)) or t2
            end

            if t then
                local point = p0 + (p1 - p0) * t
                bestPoint = point
                break
            end
        end
    end

    if not bestPoint then
        for i = #waypoints, 1, -1 do
            if (waypoints[i] - origin).Magnitude <= radius then
                bestPoint = waypoints[i]
                break
            end
        end
    end

    if not bestPoint then
        return nil
    end

    local pointGround = Utils:GetPositionOnGround(bestPoint)
    local lookAt = Utils:GetPositionOnGround(waypoints[#waypoints])
    local flatTarget = Vector3.new(lookAt.X, pointGround.Y, lookAt.Z)

    return CFrame.lookAt(pointGround, flatTarget)
end

-- return 2 values Value1 = Waypoint index Value2 = Progress from Waypoint to Waypoint + 1
function EnemyUtils:FindWaypointIndexFromCFrame(waypoints: { [number]: Vector3 }, origin: CFrame): (number, number)
    local position = origin.Position

    local closestIndex = nil
    local closestDistance = math.huge
    local closestT = 0

    for i = 2, #waypoints do
        local p0 = waypoints[i - 1]
        local p1 = waypoints[i]

        local segment = p1 - p0
        local lengthSq = segment:Dot(segment)

        if lengthSq == 0 then
            continue
        end

        local t = (position - p0):Dot(segment) / lengthSq
        t = math.clamp(t, 0, 1)

        local closestPoint = p0 + segment * t
        local distance = (position - closestPoint).Magnitude

        if distance < closestDistance then
            closestDistance = distance
            closestIndex = i
            closestT = t
        end
    end

    return closestIndex, closestT
end

function EnemyUtils:ReverseWaypointIndex(waypoints: {}, waypoint): number
    return math.max(1, #waypoints - waypoint)
end

function EnemyUtils:ReversePathProgress(progress: number): number
    return 1 - progress
end

function EnemyUtils:GetPathLength(mapId: string, pathIndex: number)
    local path = EnemyUtils:GetPath(mapId, pathIndex)
    local pathLength = EnemyUtils:GetCacheValue(cachedPathLength, mapId, pathIndex)

    if not pathLength then
        local totalLength = 0
        local prevWaypointPos = nil

        for _, waypointPos in path do
            if prevWaypointPos then
                totalLength += (waypointPos - prevWaypointPos).Magnitude
            end
            prevWaypointPos = waypointPos
        end

        pathLength = totalLength
        EnemyUtils:SetCacheValue(cachedPathLength, mapId, pathIndex, pathLength)
    end
    return pathLength
end

function EnemyUtils:GetSegmentLength(mapId: string, pathIndex: number, currentWaypoint: number): number
    local path = EnemyUtils:GetPath(mapId, pathIndex)
    local segmentLength = EnemyUtils:GetCacheValue(cachedSegmentLength, mapId, pathIndex, currentWaypoint)

    if not segmentLength then
        local currentPos = path[currentWaypoint]
        local nextPos = path[currentWaypoint + 1]

        if nextPos then
            segmentLength = (currentPos - nextPos).Magnitude
        else
            segmentLength = math.huge
        end
        EnemyUtils:SetCacheValue(cachedSegmentLength, mapId, pathIndex, currentWaypoint, segmentLength)
    end
    return segmentLength
end

function EnemyUtils:GetDistanceTraveled(
    mapId: string,
    pathIndex: number,
    currentWaypoint: number,
    progress: number,
    isReversed: boolean
)
    local path = EnemyUtils:GetPath(mapId, pathIndex)
    local length = 0

    for index = 1, currentWaypoint do
        local waypointPos = path[index]
        local prevWaypointPos = path[index - 1]
        if not waypointPos or not prevWaypointPos then
            continue
        end

        length += (waypointPos - prevWaypointPos).Magnitude
    end

    local waypointPos = path[currentWaypoint]
    local nextWaypointPos = path[currentWaypoint + 1]
    if nextWaypointPos then
        if isReversed then
            progress = 1 - progress
        end
        length += (waypointPos - nextWaypointPos).Magnitude * progress
    end
    return length
end

-- The path's length up to each waypoint (prefix[1] = 0), cached per path. Nil if a
-- waypoint isn't a Vector3
local function getPathPrefix(mapId: string, path: { Vector3 }): { number }?
    local mapPrefixes = cachedPathPrefixLength[mapId]
    if not mapPrefixes then
        mapPrefixes = setmetatable({}, { __mode = "k" })
        cachedPathPrefixLength[mapId] = mapPrefixes
    end

    local prefix = mapPrefixes[path]
    if not prefix then
        for i = 1, #path do
            if typeof(path[i]) ~= "Vector3" then
                return nil
            end
        end
        prefix = table.create(#path)
        prefix[1] = 0
        for i = 2, #path do
            prefix[i] = prefix[i - 1] + (path[i] - path[i - 1]).Magnitude
        end
        mapPrefixes[path] = prefix
    end
    return prefix
end

function EnemyUtils:GetTotalPathProgress(
    currentPosition: Vector3,
    mapId: string,
    pathIndex: number,
    currentWaypoint: number,
    enemyId: string
): number
    local path = EnemyUtils:GetPath(mapId, pathIndex)
    if not path then
        return 0
    end

    if
        typeof(currentWaypoint) == "number"
        and currentWaypoint >= 1
        and currentWaypoint <= #path
        and currentWaypoint % 1 == 0
    then
        local prefix = getPathPrefix(mapId, path)
        if prefix then
            return prefix[currentWaypoint] + (currentPosition - path[currentWaypoint]).Magnitude
        end
    end

    local totalProgress = 0
    local prevWaypointPos = nil
    for i = 1, currentWaypoint do
        local waypointPos = path[i]
        if prevWaypointPos then
            totalProgress += (waypointPos - prevWaypointPos).Magnitude
        end
        prevWaypointPos = waypointPos
    end
    local lastReachedWaypoint = path[currentWaypoint]
    if lastReachedWaypoint then
        totalProgress += (currentPosition - lastReachedWaypoint).Magnitude
    end
    return totalProgress
end

-- How far along its path (studs from the first waypoint) something at `currentWaypoint`
-- and `progress` is, from those exact values rather than its (cached, snapped) CFrame.
-- Reversed (walking back, e.g. knocked back) measures progress from the next waypoint, as
-- GetCFrame places it
function EnemyUtils:GetDistanceAlongPath(
    mapId: string,
    pathIndex: number | string,
    currentWaypoint: number,
    progress: number,
    isReversed: boolean?
): number?
    local path = EnemyUtils:GetPath(mapId, pathIndex)
    local prefix = path and getPathPrefix(mapId, path)
    local waypointLength = prefix and prefix[currentWaypoint]
    if not waypointLength then
        return nil
    end

    local nextLength = prefix[currentWaypoint + 1]
    if not nextLength then
        return waypointLength
    end

    local segmentProgress = math.clamp(if isReversed then 1 - progress else progress, 0, 1)
    return waypointLength + (nextLength - waypointLength) * segmentProgress
end

function EnemyUtils:GetCFrameFromProgress(
    mapId: string,
    pathIndex: number,
    progress: number,
    isReversed: boolean?
): CFrame?
    local path = EnemyUtils:GetPath(mapId, pathIndex)
    if not path or #path < 2 then
        return
    end

    local totalLength = EnemyUtils:GetPathLength(mapId, pathIndex)
    progress = math.clamp(progress, 0, totalLength)

    local rayOffset = Vector3.new(0, 2, 0)
    local map = Nodes.GET_MAP:InvokeSelf(mapId)
    local traveled = 0

    for i = 1, #path - 1 do
        local a = path[i]
        local b = path[i + 1]
        local segLen = (b - a).Magnitude

        if traveled + segLen >= progress then
            local t = (progress - traveled) / segLen
            local worldPos = a:Lerp(b, t)
            local lookTarget = isReversed and a or b

            local posOnGround = Utils:GetPositionOnGround(worldPos, { map }, nil, rayOffset)
            local lookOnGround = Utils:GetPositionOnGround(lookTarget, { map }, nil, rayOffset)

            return CFrame.new(posOnGround, lookOnGround)
        end

        traveled += segLen
    end

    -- At or past end of path
    local last = path[#path]
    local secondLast = path[#path - 1]
    local posOnGround = Utils:GetPositionOnGround(last, { map }, nil, rayOffset)
    local lookOnGround = Utils:GetPositionOnGround(secondLast, { map }, nil, rayOffset)
    return CFrame.new(posOnGround, lookOnGround)
end

function EnemyUtils:GetFurthestWaypoint(path: { [number]: Vector3 }, origin: CFrame, range: number?)
    local range = range or math.huge
    local waypointIndex = #path
    local furthestMag = 0

    for index, waypointPosition in path do
        local mag = (waypointPosition - origin.Position).Magnitude
        if mag <= range / 2 and mag >= furthestMag then
            waypointIndex = index
            furthestMag = mag
        end
    end

    return math.max(2, waypointIndex)
end

-- How far above the ground an enemy model's root sits: its Offset attribute, or 3 studs
-- at its scale
function EnemyUtils:GetModelOffset(enemyModel: Model, scale: number?): Vector3
    return enemyModel:GetAttribute("Offset") or Vector3.new(0, 3 * (scale or enemyModel:GetScale()), 0)
end

function EnemyUtils:GetModelCFrame(
    enemyModel: Model,
    mapId: string,
    pathIndex: number,
    currentWaypoint: number,
    pathProgress: number,
    isReversed: boolean?
): CFrame
    local currentCFrame: CFrame? = self:GetCFrame(mapId, pathIndex, currentWaypoint, pathProgress, isReversed)

    if currentCFrame then
        return currentCFrame + self:GetModelOffset(enemyModel)
    end

    return CFrame.new()
end

function EnemyUtils:GetCFrame(
    mapId: string,
    pathIndex: number,
    currentWaypoint: number,
    pathProgress: number,
    isReversed: boolean?
): CFrame?
    local isReversed = isReversed or false
    local nextWaypoint = currentWaypoint + 1

    if isReversed then
        currentWaypoint, nextWaypoint = nextWaypoint, currentWaypoint
    end

    local clampedProgress = math.clamp(pathProgress, 0, 0.999)
    local trimmedProgress = Utils:TrimNumber(clampedProgress, 2)
    local currentCFrame = EnemyUtils:GetCacheValue(
        cachedCFrames,
        mapId,
        pathIndex,
        currentWaypoint,
        trimmedProgress,
        tostring(isReversed)
    )

    if not currentCFrame then
        local path = EnemyUtils:GetPath(mapId, pathIndex)
        if not path then
            warn(`Path not found for {pathIndex}: `, path)
            return
        end

        local currentWaypointPosition: Vector3 = path[currentWaypoint]
        local nextWaypointPosition: Vector3 = path[nextWaypoint]

        if not currentWaypointPosition or not nextWaypointPosition then
            if currentWaypointPosition then
                return EnemyUtils:GetCFrame(mapId, pathIndex, currentWaypoint - 1, 1, isReversed)
            end
            return
        end

        local map = Nodes.GET_MAP:InvokeSelf(mapId)
        local rayOffset = Vector3.new(0, 2, 0)
        local currentPosition = currentWaypointPosition:Lerp(nextWaypointPosition, clampedProgress)
        local posOnGround1, part1 = Utils:GetPositionOnGround(currentPosition, { map }, nil, rayOffset)
        local posOnGround2, part2 = Utils:GetPositionOnGround(nextWaypointPosition, { map }, nil, rayOffset)

        currentCFrame = CFrame.new(posOnGround1, posOnGround2)
        EnemyUtils:SetCacheValue(
            cachedCFrames,
            mapId,
            pathIndex,
            currentWaypoint,
            trimmedProgress,
            tostring(isReversed),
            currentCFrame
        )
    end
    return currentCFrame
end

-- function EnemyUtils:GetPathProgressFromPosition(mapId: string, pathIndex: number,
-- position: Vector3): number? local path = EnemyUtils:GetPath(mapId, pathIndex) if not
-- path then warn(`Path {pathIndex} not found on map {mapId}`) return end

--  local total = 0 local closestProgress = 0 local closestDist = math.huge

--  for i = 1, #path - 1 do local a = path[i] local b = path[i + 1] local ab = b - a local
--  ap = position - a

--      local t = ap:Dot(ab) / ab:Dot(ab)
--      t = math.clamp(t, 0, 1)

--      local projected = a + ab * t
--      local dist = (position - projected).Magnitude

--      if dist < closestDist then
--          closestDist = dist
--          closestProgress = total + (ab.Magnitude * t)
--      end

--      total += ab.Magnitude
--  end

--  return closestProgress end

-- function EnemyUtils:GetPositionFromPathProgress(mapId: string, pathIndex: number,
-- progress: number): Vector3? local path = EnemyUtils:GetPath(mapId, pathIndex) if not
-- path then warn(`Path {pathIndex} not found on map {mapId}`) return end

--  if progress <= 0 then return path[1] end

--  local traveled = 0

--  for i = 1, #path - 1 do local a = path[i] local b = path[i + 1] local segmentLength =
--  (b - a).Magnitude

--      if traveled + segmentLength >= progress then
--          local t = (progress - traveled) / segmentLength
--          return a:Lerp(b, t)
--      end

--      traveled += segmentLength
--  end

--  return path[#path] end

function EnemyUtils:GetEnemyModel(enemyData: {}): Model?
    if enemyData.SoulFurnaceUnitData then
        const UnitModel = require("./UnitUtils/UnitModel")
        local unitData = enemyData.SoulFurnaceUnitData
        return UnitModel(unitData.Asset, unitData)
    end
    local enemyName = enemyData.ModelName or enemyData.Name or "Template"
    local enemyModel: Model = AssetLoader:GetEnemyModel(enemyName)
    if not enemyModel then
        warn(`UNABLE TO GET ENEMY MODEL FOR {enemyName}!`)
        for key, value in enemyData or {} do
            warn(key, value)
        end
        enemyModel = Assets.Enemies.BasicNonHumanoid
    end
    return enemyModel:Clone()
end

-- The scale an enemy's model is built at (see BuildEnemyClient)
function EnemyUtils:GetModelScale(enemyModel: Model, enemyData: {}): number
    if enemyModel:HasTag("StaticScale") then
        return enemyModel:GetScale()
    end

    local typeKey = Information.Enemies:GetEnemyTypeKey(enemyData.Type)
    return enemyData.Scale
        or enemyModel:GetAttribute("Scale")
        or Information.Enemies:GetEnemyScale(typeKey)
        or enemyModel:GetScale()
end

function EnemyUtils:BuildEnemyClient(enemyData: {})
    local player = game.Players.LocalPlayer
    local _replicationFolder = player.PlayerGui:FindFirstChild("_providedEnemies")
    local enemyModel = self:GetEnemyModel(enemyData)

    local goalScale = self:GetModelScale(enemyModel, enemyData)
    if goalScale ~= enemyModel:GetScale() then
        enemyModel:ScaleTo(goalScale)
    end

    enemyModel.PrimaryPart.Anchored = true
    enemyModel.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic

    EnemyUtils:OptimizeModel(enemyModel)
    Utils:SetCollisionGroup(enemyModel, "Enemy")

    enemyModel:AddTag("Enemy")
    enemyModel:AddTag("Hoverable")
    enemyModel:AddTag("HighlightOnHover")
    Utils:TagModel(enemyModel, "EnemyCollision")
    return enemyModel
end

function EnemyUtils:BuildSummonClient(modelName: string, enemyData: {})
    local enemyModel = Assets.Enemies.Example.BasicNonHumanoid:Clone()
    enemyModel.PrimaryPart.Anchored = true
    enemyModel.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic

    EnemyUtils:OptimizeModel(enemyModel)
    Utils:SetCollisionGroup(enemyModel, "Summon")

    enemyModel:AddTag("Summon")
    enemyModel:AddTag("Hoverable")
    enemyModel:AddTag("HighlightOnHover")
    Utils:TagModel(enemyModel, "SummonCollision")
    return enemyModel
end

function EnemyUtils:OptimizeModel(model: Model)
    local hasHoverMesh = false
    for _, part: BasePart in model:QueryDescendants("BasePart") do
        part.Massless = true
        part.EnableFluidForces = false
        part.CanCollide = false
        -- part.CanQuery = false
        part.CanTouch = false
        part.CastShadow = false

        -- Asset delivery disables queries; explicitly marked body meshes opt back in.
        if part:IsA("MeshPart") and part:HasTag("HoverMesh") then
            part.CanQuery = true
            hasHoverMesh = true
        elseif part == model.PrimaryPart then
            part.CanQuery = true
        end
    end
    if hasHoverMesh and model.PrimaryPart then
        model.PrimaryPart.CanQuery = model.PrimaryPart:IsA("MeshPart") and model.PrimaryPart:HasTag("HoverMesh")
    end
end

-- // Stat Calculation
function EnemyUtils:IsReversed(replicaData): boolean
    return replicaData and replicaData.Reversed ~= nil
end

function EnemyUtils:GetAnimation(enemyModel: Model, animationName: string, strict: boolean?): Animation?
    local localAnimations = enemyModel:FindFirstChild("Animations")
    local globalAnimations = EnemyAnimations

    for i, directory in { localAnimations, globalAnimations } do
        if (strict and localAnimations) and directory ~= localAnimations then
            continue
        end

        local animation = directory:FindFirstChild(animationName)
        if animation then
            return animation
        end
    end
    -- warn(`Unable to find animation {animationName} for {enemyModel.Name}`)
end

function EnemyUtils:IsStunned(replicaData): boolean
    -- Held like a Stun without a status effect (Enemy.Immobilize)
    if replicaData.Immobilized and next(replicaData.Immobilized) then
        return true
    end

    for effectName in replicaData.StatusEffects do
        local effectInfo = Information.StatusEffects.Effects[effectName]
        if not effectInfo then
            continue
        end
        if effectInfo.Stun then
            return true
        end
    end

    return false
end

-- Held enemies (a status effect tagged "Hold", e.g. Burdened) stay in place even while
-- reversed
function EnemyUtils:IsHeld(replicaData): boolean
    for effectName in replicaData.StatusEffects do
        if Information.StatusEffects:HasTag(effectName, "Hold") then
            return true
        end
    end

    return false
end

function EnemyUtils:GetTypeInfo(enemyType: string?): typeof(Information.EnemyTypes.Boss)
    local typeInfo = Information.EnemyTypes[enemyType]
    if not typeInfo and enemyType then
        local endIndex = string.find(enemyType, "%s") or 2
        enemyType = string.sub(enemyType, 1, endIndex - 1)
        typeInfo = Information.EnemyTypes[enemyType]
    end
    return typeInfo or Information.EnemyTypes["Basic 1"]
end

function EnemyUtils:IsType(enemyModifiers: { string }, goalType: string): typeof(Information.EnemyTypes.Boss)
    for _, modifier in enemyModifiers do
        if modifier == goalType or string.find(modifier, goalType) then
            return true
        end
    end
    return false
end

-- Markers that aren't mechanics (Stationary, Elite, ...) set Suppressible = false and
-- keep applying
function EnemyUtils:IsModifierSuppressible(modifier: string): boolean
    local modifierInfo = Information.EnemyModifiers.List[modifier]
    return not modifierInfo or modifierInfo.Suppressible ~= false
end

-- The modifiers in effect: all of them, minus suppressible ones while ModifiersSuppressed
-- is set (Enemy.SuppressModifiers). May return replicaData.Modifiers itself, so don't
-- change the result
function EnemyUtils:GetActiveModifiers(replicaData: { [string]: any }): { string }
    local modifiers = replicaData.Modifiers or {}
    if not replicaData.ModifiersSuppressed then
        return modifiers
    end

    local output = {}
    for _, modifier in modifiers do
        if not EnemyUtils:IsModifierSuppressible(modifier) then
            table.insert(output, modifier)
        end
    end
    return output
end

function EnemyUtils:GetModifierSpeedMulti(replicaData: { [string]: any }): number
    local isSuppressed = replicaData.ModifiersSuppressed
    local totalMulti = 0
    for _, modifier in replicaData.Modifiers or {} do
        local modifierInfo = Information.EnemyModifiers.List[modifier]
        local speedMulti = modifierInfo and modifierInfo.SpeedMulti or 0

        -- Suppression takes away speed-ups only: an enemy mustn't get faster for losing
        -- its slow
        if speedMulti > 0 and isSuppressed and EnemyUtils:IsModifierSuppressible(modifier) then
            continue
        end

        totalMulti += speedMulti / 100
    end
    return totalMulti
end

function EnemyUtils:GetDebuffsSpeedMulti(replicaData: { [string]: any }): number
    local debuffs = replicaData.Debuffs
    return debuffs.Speed or 0
end

function EnemyUtils:GetRewindSpeed(replicaData: {}): number
    local speed = 3

    for statusEffect in replicaData.StatusEffects do
        local statusEffectInfo = Information.StatusEffects.Effects[statusEffect]
        if not statusEffectInfo then
            continue
        end
        speed = math.max(speed, statusEffectInfo.RewindSpeed or 0)
    end
    return speed
end

function EnemyUtils:GetBaseSpeed(replicaData: { [string]: any }): (boolean, number)
    if EnemyUtils:IsHeld(replicaData) then
        return true, 0
    end

    local isReverse = EnemyUtils:IsReversed(replicaData)
    if isReverse then
        return true, EnemyUtils:GetRewindSpeed(replicaData)
    end

    local isStationary = EnemyUtils:IsType(replicaData.Modifiers, "Stationary")
    if isStationary then
        return true, 0
    end

    local isStunned = EnemyUtils:IsStunned(replicaData)
    if isStunned then
        return true, 0
    end

    local baseSpeed = replicaData.DefaultSpeed
    local modifiersSpeedMulti = EnemyUtils:GetModifierSpeedMulti(replicaData)
    local debuffsSpeedMulti = EnemyUtils:GetDebuffsSpeedMulti(replicaData)
    local speedBuffMulti = math.min(debuffsSpeedMulti, 0) -- SHOULD prevent double stacking, need different strategy in the future tho i think when it comes to buffs AND debuff application
    return false, baseSpeed + (baseSpeed * modifiersSpeedMulti) - (baseSpeed * speedBuffMulti)
end

function EnemyUtils.GetCalculatedHitRate(baseHitRate: number, replicaData: { [string]: any }): number
    local modifiersSpeedMulti = EnemyUtils:GetModifierSpeedMulti(replicaData)
    local debuffsSpeedMulti = EnemyUtils:GetDebuffsSpeedMulti(replicaData)
    return baseHitRate + (baseHitRate * modifiersSpeedMulti) - (baseHitRate * debuffsSpeedMulti)
end

function EnemyUtils:GetHealth(enemyInfo: { [string]: any }): number
    local baseHealth = enemyInfo.BaseHealth or enemyInfo.MaxHealth or enemyInfo.Health or 1
    local modifiers = enemyInfo.Modifiers or {}
    local totalMulti = 0

    for _, modifier in modifiers do
        if Information.EnemyModifiers.List[modifier] then
            totalMulti += (Information.EnemyModifiers.List[modifier].HealthMulti or 0) / 100
        end
    end
    return math.round(baseHealth * (1 + totalMulti))
end

-- True while any active status effect flags CancelRegen (e.g. Burn).
function EnemyUtils:IsRegenCancelled(replicaData: { [string]: any }): boolean
    if replicaData.Attributes and replicaData.Attributes.RegenDisabled then
        return true
    end

    for effectName in replicaData.StatusEffects or {} do
        local effectInfo = Information.StatusEffects.Effects[effectName]
        if effectInfo and effectInfo.CancelRegen then
            return true
        end
    end
    return false
end

-- Modifiers on the enemy that currently do nothing, shown greyed out: suppressible ones
-- while ModifiersSuppressed is set, and Regen1..4 while regen is cancelled (their
-- ModifierFunction checks IsRegenCancelled every tick)
function EnemyUtils:GetDisabledModifiers(replicaData: { [string]: any }): { [string]: true }
    local disabled = {}
    local isSuppressed = replicaData.ModifiersSuppressed == true
    local isRegenCancelled = EnemyUtils:IsRegenCancelled(replicaData)
    if not isSuppressed and not isRegenCancelled then
        return disabled
    end

    for _, modifier in replicaData.Modifiers or {} do
        if isSuppressed and EnemyUtils:IsModifierSuppressible(modifier) then
            disabled[modifier] = true
            continue
        end

        local modifierInfo = Information.EnemyModifiers.List[modifier]
        if isRegenCancelled and modifierInfo and modifierInfo.RegenPerTick then
            disabled[modifier] = true
        end
    end
    return disabled
end

-- Non-modifier regen only (Enemy.AddRegen bonus). Regen1..4 modifiers heal through their
-- own ModifierFunction (ModifierFunctions/_Shared/Regen) so each tick is a gateable
-- activation.
function EnemyUtils:GetRegen(replicaData: { [string]: any }): number
    if EnemyUtils:IsRegenCancelled(replicaData) then
        return 0
    end

    return (replicaData.Regen or 0) / 100
end

function EnemyUtils:GetShield(enemyInfo: { [string]: any }): number
    local enemyModifiers = enemyInfo.Modifiers or {}
    local totalShields = 0

    for _, modifier in enemyModifiers do
        if Information.EnemyModifiers.List[modifier] then
            totalShields += (Information.EnemyModifiers.List[modifier].Shield or 0)
        end
    end
    return totalShields
end

function EnemyUtils:GetOverhealth(enemyInfo: { [string]: any }): number
    local enemyModifiers = enemyInfo.Modifiers or {}
    local totalOverhealth = 0

    for _, modifier in enemyModifiers do
        if Information.EnemyModifiers.List[modifier] then
            totalOverhealth += (Information.EnemyModifiers.List[modifier].Overhealth or 0)
        end
    end
    return totalOverhealth
end

return EnemyUtils
