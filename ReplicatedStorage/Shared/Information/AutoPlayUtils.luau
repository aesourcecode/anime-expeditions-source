local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = require(Shared:WaitForChild("Utils"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local Maps = require(script.Parent.Maps)

local AutoPlayUtils = {}

AutoPlayUtils.MaxPresets = 10
AutoPlayUtils.MaxPresetNameLength = 24
AutoPlayUtils.MaxRange = 100
AutoPlayUtils.MaxSlots = 6
AutoPlayUtils.MaxAutoUpgradePriority = 6
AutoPlayUtils.PlacementAttempts = 30
AutoPlayUtils.MaxPlacementZones = 6
AutoPlayUtils.MaxWave = 10000
AutoPlayUtils.MaxSavedMaps = 64
AutoPlayUtils.MaxCoordinate = 1000000
AutoPlayUtils.DefaultZoneRadius = 5

AutoPlayUtils.DefaultNonFarmUnitRange = 9
AutoPlayUtils.DefaultFarmUnitRange = 28
AutoPlayUtils.DefaultUpgradeMode = "Sequential"
AutoPlayUtils.DefaultTargeting = "First"

AutoPlayUtils.UpgradeModes = {
    Priority = true,
    Sequential = true
}
AutoPlayUtils.BlacklistedGamemodes = {
    Expedition = true,
    Trial = true,
    Lobby = true
}
AutoPlayUtils.PerActPathGamemodes = {
    Raid = true,
    VillainInvasion = true
}

function AutoPlayUtils:IsGamemodeAllowed(gamemode: string): boolean
    return not AutoPlayUtils.BlacklistedGamemodes[gamemode]
end

function AutoPlayUtils:IsPlayerAllowed(player: Player): boolean
    return true
end

function AutoPlayUtils:GetDefaultPresetName(presetIndex: number): string
    return `Preset {presetIndex}`
end

function AutoPlayUtils:GetDefaultSlot(slotIndex: number): {}
    return {
        Enabled = true,
        AutoUpgrade = false,
        AutoUpgradePriority = math.clamp(slotIndex, 1, self.MaxAutoUpgradePriority),
        Targeting = self.DefaultTargeting,
        PlacementLimit = -1,
        MaxUpgrade = -1,
        MinWave = -1,
        MaxWave = -1,
        AutoAbilityStartWave = -1,
        PlacementZones = {}
    }
end

function AutoPlayUtils:GetDefaultSlots(): {}
    local slots = {}

    for slotIndex = 1, self.MaxSlots do
        slots[tostring(slotIndex)] = self:GetDefaultSlot(slotIndex)
    end
    return slots
end

function AutoPlayUtils:GetDefaultPreset(presetIndex: number): {}
    return {
        Name = self:GetDefaultPresetName(presetIndex),
        DefaultName = true,

        NonFarmUnitRange = self.DefaultNonFarmUnitRange,
        FarmUnitRange = self.DefaultFarmUnitRange,
        UpgradeMode = self.DefaultUpgradeMode,

        Slots = self:GetDefaultSlots(),
        MapAnchors = {}
    }
end

function AutoPlayUtils:GetDefaultData(): {}
    return {
        SelectedPresetIndex = 1,
        Presets = {
            self:GetDefaultPreset(1)
        }
    }
end

function AutoPlayUtils:GetDefaultAnchor(): {}
    return {
        PathIndex = 1,
        WaypointIndex = 1,
        PathProgress = 0
    }
end

local function finiteNumber(value: any, fallback: number): number
    local number = tonumber(value)
    return if number and math.isfinite(number) then number else fallback
end

local function optionalInteger(value: any, maximum: number, minimum: number?): number
    local minimum = minimum or 1
    local number = finiteNumber(value, -1)
    return if number < minimum then -1 else math.clamp(math.floor(number), minimum, maximum)
end

local function getAnchorPosition(anchorData: {}?): Vector3?
    if typeof(anchorData) ~= "table" then
        return
    end

    local position = anchorData.Position
    if typeof(position) == "Vector3" then
        position = { X = position.X, Y = position.Y, Z = position.Z }
    end
    if typeof(position) ~= "table" then
        return
    end

    local x = finiteNumber(position.X or position[1], math.huge)
    local y = finiteNumber(position.Y or position[2], math.huge)
    local z = finiteNumber(position.Z or position[3], math.huge)
    local limit = AutoPlayUtils.MaxCoordinate
    if math.abs(x) > limit or math.abs(y) > limit or math.abs(z) > limit then
        return
    end

    return Vector3.new(x, y, z)
end

function AutoPlayUtils:IsPositionAnchor(anchorData: any): boolean
    return getAnchorPosition(anchorData) ~= nil
end

function AutoPlayUtils:NormalizeZones(zones: any): {}
    local output = {}
    if typeof(zones) ~= "table" then
        return output
    end

    for index = 1, self.MaxPlacementZones do
        local zone = zones[index]
        local position = getAnchorPosition(zone)
        if position then
            local normalized = self:GetAnchorFromCFrame(CFrame.new(position))
            normalized.Radius = math.clamp(finiteNumber(zone.Radius, self.DefaultZoneRadius), 0, self.MaxRange)
            table.insert(output, normalized)
        end
    end
    return output
end

function AutoPlayUtils:GetSlotZones(slotData: {}?, mapKey: string?): {}
    local zones = slotData and slotData.PlacementZones
    return if typeof(zones) == "table" and mapKey then self:NormalizeZones(zones[mapKey]) else {}
end

function AutoPlayUtils:GetAnchorFromCFrame(cframe: CFrame): {}
    local position = cframe.Position
    return {
        Position = {
            X = position.X,
            Y = position.Y,
            Z = position.Z
        }
    }
end

function AutoPlayUtils:GetMapKey(parameters: {}?, spawnPartName: string?): string?
    if typeof(parameters) ~= "table" then
        return
    end
    if typeof(parameters.MapName) ~= "string" then
        return
    end

    local output = parameters.MapName

    if parameters.Gamemode == "BossRush" and spawnPartName == "GateSpawnPart" then
        output ..= "Gate"
    elseif AutoPlayUtils.PerActPathGamemodes[parameters.Gamemode] then
        output ..= tostring(parameters.ActName)
    end
    return output
end

function AutoPlayUtils:SanitizePresetName(name: unknown, presetIndex: number): (string, boolean)
    local defaultName = self:GetDefaultPresetName(presetIndex)

    if typeof(name) ~= "string" then
        return defaultName, true
    end

    name = string.gsub(name, "^%s+", "")
    name = string.gsub(name, "%s+$", "")

    if #name == 0 then
        return defaultName, true
    end
    if #name > self.MaxPresetNameLength then
        name = string.sub(name, 1, self.MaxPresetNameLength)
    end

    return name, name == defaultName
end

function AutoPlayUtils:NormalizeSlot(slotData: {}, slotIndex: number): {}
    local defaultSlot = self:GetDefaultSlot(slotIndex)

    if typeof(slotData) ~= "table" then
        return defaultSlot
    end

    local output = defaultSlot
    output.Enabled = slotData.Enabled ~= false
    output.AutoUpgrade = slotData.AutoUpgrade == true
    output.AutoAbilities = if typeof(slotData.AutoAbilities) == "boolean" then slotData.AutoAbilities else nil
    output.AutoUpgradePriority =
        math.clamp(math.floor(finiteNumber(slotData.AutoUpgradePriority, slotIndex)), 1, self.MaxAutoUpgradePriority)
    output.PlacementLimit = optionalInteger(slotData.PlacementLimit, self.MaxWave)
    output.MaxUpgrade = optionalInteger(slotData.MaxUpgrade, self.MaxWave)
    output.MinWave = optionalInteger(slotData.MinWave, self.MaxWave, 0)
    output.MaxWave = optionalInteger(slotData.MaxWave, self.MaxWave)
    output.AutoAbilityStartWave = optionalInteger(slotData.AutoAbilityStartWave, self.MaxWave)

    if output.MinWave > 0 and output.MaxWave > 0 then
        output.MaxWave = math.max(output.MinWave, output.MaxWave)
    end
    if typeof(slotData.Targeting) == "string" then
        output.Targeting = slotData.Targeting
    end

    if typeof(slotData.PlacementZones) == "table" then
        local count = 0
        for mapKey, zones in slotData.PlacementZones do
            if typeof(mapKey) == "string" and #mapKey <= 100 and count < self.MaxSavedMaps then
                local normalized = self:NormalizeZones(zones)
                if #normalized > 0 then
                    output.PlacementZones[mapKey] = normalized
                    count += 1
                end
            end
        end
    end
    return output
end

function AutoPlayUtils:NormalizeAnchor(anchorData: {}?): {}
    if typeof(anchorData) ~= "table" then
        return self:GetDefaultAnchor()
    end

    local position = getAnchorPosition(anchorData)
    if position then
        return self:GetAnchorFromCFrame(CFrame.new(position))
    end

    local pathIndex = anchorData.PathIndex
    if typeof(pathIndex) ~= "number" and typeof(pathIndex) ~= "string" then
        pathIndex = 1
    end

    local waypointIndex = finiteNumber(anchorData.WaypointIndex, 1)
    local pathProgress = finiteNumber(anchorData.PathProgress, 0)

    return {
        PathIndex = pathIndex,
        WaypointIndex = math.max(math.floor(waypointIndex), 1),
        PathProgress = math.clamp(pathProgress, 0, 0.999)
    }
end

function AutoPlayUtils:NormalizePreset(preset: {}, presetIndex: number): {}
    local defaultPreset = self:GetDefaultPreset(presetIndex)

    if typeof(preset) ~= "table" then
        return defaultPreset
    end

    local output = TableUtils.Reconcile(preset, defaultPreset)
    local name, isDefaultName = self:SanitizePresetName(output.Name, presetIndex)

    output.DefaultName = output.DefaultName == true or isDefaultName
    if output.DefaultName then
        output.Name = self:GetDefaultPresetName(presetIndex)
    else
        output.Name = name
    end

    output.NonFarmUnitRange = finiteNumber(output.NonFarmUnitRange, self.DefaultNonFarmUnitRange)
    output.NonFarmUnitRange = math.clamp(output.NonFarmUnitRange, 0, self.MaxRange)

    output.FarmUnitRange = finiteNumber(output.FarmUnitRange, self.DefaultFarmUnitRange)
    output.FarmUnitRange = math.clamp(output.FarmUnitRange, output.NonFarmUnitRange, self.MaxRange)

    if not self.UpgradeModes[output.UpgradeMode] then
        output.UpgradeMode = self.DefaultUpgradeMode
    end

    local slots = {}
    for slotIndex = 1, self.MaxSlots do
        local key = tostring(slotIndex)
        slots[key] = self:NormalizeSlot(
            if typeof(preset.Slots) == "table" then preset.Slots[key] or preset.Slots[slotIndex] else nil,
            slotIndex
        )
    end
    output.Slots = slots

    local mapAnchors = {}
    local anchorCount = 0
    for mapId, anchorData in (if typeof(output.MapAnchors) == "table" then output.MapAnchors else {}) do
        if typeof(mapId) == "string" and #mapId <= 100 and anchorCount < self.MaxSavedMaps then
            mapAnchors[mapId] = self:NormalizeAnchor(anchorData)
            anchorCount += 1
        end
    end
    output.MapAnchors = mapAnchors

    return output
end

function AutoPlayUtils:NormalizeData(autoPlayData: {}?): {}
    if typeof(autoPlayData) ~= "table" then
        return self:GetDefaultData()
    end

    local output = TableUtils.Reconcile(autoPlayData, self:GetDefaultData())
    local presets = {}

    for _, preset in (if typeof(output.Presets) == "table" then output.Presets else {}) do
        if #presets >= self.MaxPresets then
            break
        end
        table.insert(presets, self:NormalizePreset(preset, #presets + 1))
    end

    if #presets == 0 then
        table.insert(presets, self:GetDefaultPreset(1))
    end

    output.Presets = presets
    output.SelectedPresetIndex = finiteNumber(output.SelectedPresetIndex, 1)
    output.SelectedPresetIndex = math.clamp(math.floor(output.SelectedPresetIndex), 1, #presets)

    return output
end

function AutoPlayUtils:CompactPresetNames(presets: {})
    for presetIndex, preset in presets do
        if preset.DefaultName then
            preset.Name = self:GetDefaultPresetName(presetIndex)
        end
    end
end

function AutoPlayUtils:GetSelectedPreset(autoPlayData: {}): {}?
    local normalized = self:NormalizeData(autoPlayData)
    return normalized.Presets[normalized.SelectedPresetIndex]
end

function AutoPlayUtils:GetMapAnchor(preset: {}, mapKey: string, parameters: {}?): {}
    local mapAnchors = if preset and typeof(preset.MapAnchors) == "table" then preset.MapAnchors else {}
    if mapAnchors[mapKey] then
        return self:NormalizeAnchor(mapAnchors[mapKey])
    end

    local anchor = self:GetDefaultAnchor()
    if
        typeof(parameters) == "table"
        and parameters.Gamemode == "BossRush"
        and mapKey == self:GetMapKey(parameters, "GateSpawnPart")
    then
        anchor.PathIndex = 2
    elseif typeof(parameters) == "table" and AutoPlayUtils.PerActPathGamemodes[parameters.Gamemode] then
        local actData = Maps:GetActData(parameters.Gamemode, parameters.MapName, parameters.ActName)
        if actData and actData.ProgressionIndex then
            anchor.PathIndex = actData.ProgressionIndex
        end
    end
    return anchor
end

function AutoPlayUtils:GetPath(paths: {}, pathIndex: any): { [number]: Vector3 }?
    if typeof(paths) ~= "table" then
        return
    end

    pathIndex = pathIndex or 1
    if typeof(pathIndex) == "number" then
        pathIndex = math.abs(pathIndex)
        return paths[pathIndex] or paths[tostring(pathIndex)]
    end
    if typeof(pathIndex) == "string" then
        local pathName = string.gsub(pathIndex, "REVERSE_", "")
        return paths[pathName] or paths[tostring(pathName)]
    end
end

function AutoPlayUtils:GetClosestPointOnPath(
    waypoints: { [number]: Vector3 },
    origin: Vector3
): (number?, number?, Vector3?, number?)
    if typeof(waypoints) ~= "table" then
        return
    end

    local originFlat = Vector3.new(origin.X, 0, origin.Z)
    local closestWaypointIndex = nil
    local closestPathProgress = nil
    local closestPosition = nil
    local closestDistance = math.huge

    for waypointIndex = 1, #waypoints - 1 do
        local p0 = waypoints[waypointIndex]
        local p1 = waypoints[waypointIndex + 1]
        local flatP0 = Vector3.new(p0.X, 0, p0.Z)
        local flatP1 = Vector3.new(p1.X, 0, p1.Z)
        local segment = flatP1 - flatP0
        local lengthSq = segment:Dot(segment)

        if lengthSq == 0 then
            continue
        end

        local pathProgress = (originFlat - flatP0):Dot(segment) / lengthSq
        pathProgress = math.clamp(pathProgress, 0, 0.999)

        local flatPosition = flatP0 + segment * pathProgress
        local distance = (originFlat - flatPosition).Magnitude

        if distance < closestDistance then
            closestWaypointIndex = waypointIndex
            closestPathProgress = pathProgress
            closestPosition = p0:Lerp(p1, pathProgress)
            closestDistance = distance
        end
    end

    return closestWaypointIndex, closestPathProgress, closestPosition, closestDistance
end

function AutoPlayUtils:GetClosestAnchor(paths: {}, origin: Vector3): ({}?, Vector3?)
    if typeof(paths) ~= "table" then
        return
    end

    local closestAnchor = nil
    local closestPosition = nil
    local closestDistance = math.huge

    for pathIndex, waypoints in paths do
        local waypointIndex, pathProgress, position, distance = self:GetClosestPointOnPath(waypoints, origin)
        if not waypointIndex or not distance then
            continue
        end

        if distance < closestDistance then
            closestAnchor = {
                PathIndex = pathIndex,
                WaypointIndex = waypointIndex,
                PathProgress = pathProgress
            }
            closestPosition = position
            closestDistance = distance
        end
    end

    return closestAnchor, closestPosition
end

function AutoPlayUtils:GetAnchorCFrameFromPath(path: { [number]: Vector3 }?, anchor: {}, map: Instance?): CFrame?
    local anchor = self:NormalizeAnchor(anchor)
    if typeof(path) ~= "table" or #path == 0 then
        return
    end

    local waypointIndex = tonumber(anchor.WaypointIndex) or 1
    local pathProgress = tonumber(anchor.PathProgress) or 0
    waypointIndex = math.clamp(math.floor(waypointIndex), 1, math.max(#path - 1, 1))
    pathProgress = math.clamp(pathProgress, 0, 0.999)

    local currentPosition = path[waypointIndex]
    local nextPosition = path[waypointIndex + 1] or currentPosition
    local targetPosition = currentPosition:Lerp(nextPosition, pathProgress)
    local groundPosition =
        Utils:GetPositionOnGround(targetPosition, if map then { map } else nil, nil, Vector3.new(0, 2, 0))

    if currentPosition == nextPosition then
        return CFrame.new(groundPosition)
    end
    return CFrame.new(groundPosition, nextPosition)
end

function AutoPlayUtils:GetAnchorCFrameFromPosition(anchor: {}, map: Instance?): CFrame?
    local position = getAnchorPosition(anchor)
    if not position then
        return
    end

    local groundPosition = Utils:GetPositionOnGround(position, if map then { map } else nil, nil, Vector3.new(0, 20, 0))
    return CFrame.new(groundPosition)
end

function AutoPlayUtils:GetAnchorCFrameFromPaths(paths: {}, anchor: {}, map: Instance?): CFrame?
    local anchor = self:NormalizeAnchor(anchor)
    local positionCFrame = self:GetAnchorCFrameFromPosition(anchor, map)
    if positionCFrame then
        return positionCFrame
    end

    local path = self:GetPath(paths, anchor.PathIndex)
    return self:GetAnchorCFrameFromPath(path, anchor, map)
end

function AutoPlayUtils:GetAnchorCFrame(mapClass: any, preset: {}): CFrame?
    local parameters = mapClass:GetParameters()
    local spawnPartName = if mapClass.GetSpawnPartName then mapClass:GetSpawnPartName() else nil
    local mapKey = self:GetMapKey(parameters, spawnPartName) or mapClass:GetMapID()
    local anchor = self:GetMapAnchor(preset, mapKey, parameters)
    local map = mapClass:GetMap()
    return self:GetAnchorCFrameFromPaths(mapClass:GetRawPaths(), anchor, map)
end

function AutoPlayUtils:GetRandomPlacementCFrame(
    anchorCFrame: CFrame,
    minRadius: number,
    maxRadius: number,
    halfHeight: number,
    map: Instance?,
    random: Random?
): CFrame
    local random = random or Random.new()
    local minRadius = math.max(minRadius or 0, 0)
    local maxRadius = math.max(maxRadius or 0, minRadius)
    local radius = minRadius

    if maxRadius > minRadius then
        local roll = random:NextNumber()
        radius = math.sqrt((minRadius ^ 2) + roll * ((maxRadius ^ 2) - (minRadius ^ 2)))
    end

    local angle = random:NextNumber(0, math.pi * 2)
    local offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
    local position = anchorCFrame.Position + offset
    local groundPosition = Utils:GetPositionOnGround(position, if map then { map } else nil, nil, Vector3.new(0, 20, 0))
    local rotation = random:NextNumber(-math.pi, math.pi)

    return CFrame.new(groundPosition + Vector3.new(0, halfHeight, 0)) * CFrame.Angles(0, rotation, 0)
end

return AutoPlayUtils
