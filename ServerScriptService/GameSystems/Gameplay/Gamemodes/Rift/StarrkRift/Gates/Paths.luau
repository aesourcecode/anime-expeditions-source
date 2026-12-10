local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local StarrkRiftInfo = require(ReplicatedStorage.Shared.Information.Events.StarrkRift)
local Constants = require(script.Parent.Constants)

local PathFadeInfo = TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PathTweens: { [BasePart]: Tween } = {}

local Paths = {}

function Paths.GetPathKey(game, pathIndex: number)
    local rawPaths = game.MapClass and game.MapClass:GetRawPaths()
    if not rawPaths then
        return nil
    end
    if rawPaths[pathIndex] then
        return pathIndex
    end
    if rawPaths[tostring(pathIndex)] then
        return tostring(pathIndex)
    end
    return nil
end

function Paths.GetGatePaths(game): { number }
    local rawPaths = game.MapClass and game.MapClass:GetRawPaths()
    local gatePaths = {}
    if rawPaths then
        for pathKey in rawPaths do
            local pathIndex = tonumber(pathKey)
            if pathIndex and pathIndex > Constants.MainPathIndex then
                table.insert(gatePaths, pathIndex)
            end
        end
    end
    table.sort(gatePaths)
    return gatePaths
end

function Paths.GetInactiveGatePaths(game): { number }
    local inactivePaths = {}
    for _, pathIndex in Paths.GetGatePaths(game) do
        local gate = game.Gates and game.Gates[pathIndex]
        if gate and (gate.Open or gate.Opening) then
            continue
        end
        table.insert(inactivePaths, pathIndex)
    end
    return inactivePaths
end

function Paths.GetGateNumber(game, pathIndex: number): number
    return table.find(Paths.GetGatePaths(game), pathIndex) or math.max(1, pathIndex - 1)
end

function Paths.GetPathStart(game, pathIndex: number): Vector3?
    local rawPaths = game.MapClass and game.MapClass:GetRawPaths()
    local pathKey = Paths.GetPathKey(game, pathIndex)
    local waypoints = pathKey and rawPaths and rawPaths[pathKey]
    if not waypoints then
        return nil
    end
    local position = waypoints[1]
    if typeof(position) == "Vector3" then
        return position
    end
    return nil
end

-- there is little enough activity that i don't need to put this on client... will change
-- if somehow it's truly necessary
local function FadePathPart(part: BasePart, isVisible: boolean, instant: boolean)
    if part:GetAttribute("ShownTransparency") == nil then
        part:SetAttribute("ShownTransparency", part.Transparency)
    end

    local shownTransparency = part:GetAttribute("ShownTransparency")
    local goalTransparency = if isVisible then shownTransparency else 0.5
    local activeTween = PathTweens[part]
    if activeTween then
        activeTween:Cancel()
        PathTweens[part] = nil
    end

    part.CanCollide = isVisible
    if instant then
        part.Transparency = goalTransparency
        return
    end

    local tween = TweenService:Create(part, PathFadeInfo, { Transparency = goalTransparency })
    PathTweens[part] = tween
    tween.Completed:Once(function()
        if PathTweens[part] == tween then
            PathTweens[part] = nil
        end
    end)
    tween:Play()
end

function Paths.SetPathVisible(game, pathIndex: number, isVisible: boolean, instant: boolean?)
    local map = game.MapClass and game.MapClass:GetMap()
    if not map then
        return
    end

    local shouldSnap = instant == true
    local pathModels = map:FindFirstChild("PathModel") or map:FindFirstChild("PathModels")
    if pathModels then
        for _, child in pathModels:GetChildren() do
            local meshPathIndex = tonumber(child.Name) or child.Name
            if meshPathIndex ~= pathIndex or not child:IsA("BasePart") then
                continue
            end
            FadePathPart(child, isVisible, shouldSnap)
        end
    end
end

local function SetPortalPartVisible(part: BasePart, isVisible: boolean)
    if part:GetAttribute("ShownTransparency") == nil then
        part:SetAttribute("ShownTransparency", part.Transparency)
    end

    local shownTransparency = part:GetAttribute("ShownTransparency")
    part.Transparency = if isVisible then shownTransparency else 1
    for _, descendant in part:GetDescendants() do
        if descendant:IsA("ParticleEmitter") then
            descendant.Enabled = isVisible
        end
    end
end

-- Portal1 is the spawner. Portal2 is the base.
function Paths.SetPortalSideVisibility(game, pathIndex: number, side: string?, isVisible: boolean)
    local map = game.MapClass and game.MapClass:GetMap()
    local portals = map and map:FindFirstChild("Portals")
    local portalFolder = portals and portals:FindFirstChild(tostring(pathIndex))
    if not portalFolder or not portalFolder:IsA("Folder") then
        return
    end

    local spawnerPart = portalFolder:FindFirstChild("Portal1")
    local basePart = portalFolder:FindFirstChild("Portal2")
    if side ~= "Base" and spawnerPart and spawnerPart:IsA("BasePart") then
        SetPortalPartVisible(spawnerPart, isVisible)
    end
    if side ~= "Spawner" and basePart and basePart:IsA("BasePart") then
        SetPortalPartVisible(basePart, isVisible)
    end
end

function Paths.DisableExtraPaths(game)
    local rawPaths = game.MapClass and game.MapClass:GetRawPaths()
    if not rawPaths then
        return
    end

    for _, pathIndex in Paths.GetGatePaths(game) do
        local pathKey = Paths.GetPathKey(game, pathIndex)
        if pathKey then
            game.MapClass:DisablePath(pathKey)
            Paths.SetPathVisible(game, pathIndex, false, true)
            Paths.SetPortalSideVisibility(game, pathIndex, nil, false)
        end
    end
end

function Paths.SetMarker(game, pathIndex: number, position: Vector3?, label: string?, closeDuration: number?)
    local markers = table.clone(game.Replica.Data.GateMarkers or {})
    local key = tostring(pathIndex)
    if position then
        local marker = {
            PathIndex = pathIndex,
            GateNumber = Paths.GetGateNumber(game, pathIndex),
            Position = position,
            Radius = StarrkRiftInfo.GateZoneRadius,
            Label = label or "SEND UNIT"
        }
        if closeDuration and closeDuration > 0 then
            marker.CloseDuration = closeDuration
            marker.CloseStartedAt = game.TimeManager.Time
        end
        markers[key] = marker
    else
        markers[key] = nil
    end
    game.Replica:Set({ "GateMarkers" }, markers)
end

function Paths.Reset(game)
    for part, tween in PathTweens do
        tween:Cancel()
        PathTweens[part] = nil
    end

    if game.Replica then
        game.Replica:Set({ "GateMarkers" }, {})
    end

    Paths.DisableExtraPaths(game)
end

return Paths
