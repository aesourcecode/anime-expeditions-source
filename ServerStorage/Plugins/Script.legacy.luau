local mainPath = game.Workspace.TestMap.Paths["1"]
local waypoints = {}

for i = 1, #mainPath:GetChildren() do
    waypoints[i] = mainPath:FindFirstChild(tostring(i)).Position
end

local function GetPathProgressFromPosition(mapId: string, pathIndex: number, position: Vector3): number?
    local path = waypoints
    local total = 0
    local closestProgress = 0
    local closestDist = math.huge

    for i = 1, #path - 1 do
        local a = path[i]
        local b = path[i + 1]
        local ab = b - a
        local ap = position - a

        local t = ap:Dot(ab) / ab:Dot(ab)
        t = math.clamp(t, 0, 1)

        local projected = a + ab * t
        local dist = (position - projected).Magnitude

        if dist < closestDist then
            closestDist = dist
            closestProgress = total + (ab.Magnitude * t)
        end

        total += ab.Magnitude
    end

    return closestProgress
end

local function GetPositionFromPathProgress(mapId: string, pathIndex: number, progress: number): Vector3?
    local path = waypoints
    if progress <= 0 then
        return path[1]
    end

    local traveled = 0

    for i = 1, #path - 1 do
        local a = path[i]
        local b = path[i + 1]
        local segmentLength = (b - a).Magnitude

        if traveled + segmentLength >= progress then
            local t = (progress - traveled) / segmentLength
            return a:Lerp(b, t)
        end

        traveled += segmentLength
    end

    return path[#path]
end

local function GetPathLength(mapId: string, pathIndex: number)
    local path = waypoints
    local pathLength = nil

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
    end
    return pathLength
end

local pathLenght = 131.57488918304443
local progress = 100
local position = Vector3.new(82.8668441772461, 0.18350601196289062, -188.37188720703125)

if pathLenght ~= GetPathLength() then
    progress = GetPathProgressFromPosition(nil, nil, position)
end

local _newPosition = GetPositionFromPathProgress(nil, nil, progress)
local part = Instance.new("Part", game.Workspace.TestMap)
part.Anchored = true
part.Size = Vector3.new(1, 1, 1)
part.Color = Color3.new(1, 0, 0.0156863)
part.Material = Enum.Material.Neon

task.spawn(function()
    task.wait(2)
    part:Destroy()
end)
