local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local GameMapClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.MapClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerGroupClass = require(ServerStorage.Modules.PlayerGroupClass)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)

local MapClass = {}
MapClass.__index = MapClass

type MapClass = typeof(setmetatable(
    {} :: {
        LevelReached: Signal.Signal<number>
    },
    MapClass
))
export type Class = GameMapClass.Class & MapClass

local function getSectionFromPart(part: BasePart, backgrounds: Model)
    for _, sectionModel in backgrounds:GetChildren() do
        if part:IsDescendantOf(sectionModel) then
            return sectionModel
        end
    end
end

function MapClass.new(params: Types.QueueData, playerGroup: PlayerGroupClass.Class)
    local self = setmetatable(GameMapClass.new(params, playerGroup) :: any, MapClass) :: Class
    setmetatable(MapClass, GameMapClass)

    self.LevelReached = Signal.new()
    self.Maid:GiveTask(self.LevelReached)

    self.SectionMetadata = {}
    self.VirtualFrontZ = 0
    self.OriginZ = 0
    self.OriginCF = CFrame.new()
    self.PendingStopDistance = nil
    self.QueueMaid = Maid.new()
    self.Maid:GiveTask(self.QueueMaid)

    self.CheckpointOrigins = {}
    self.RelativeGroupPaths = {}
    self.SectionPlacementParts = {}
    self.PathPlacementPoints = {}
    self.RawSectionPoints = {}

    self.PathsLoaded:Connect(function(paths: {})
        local pathNames = TableUtils.Keys(paths)
        self.PathGroups = ExpeditionsInfo:BuildPathGroups(pathNames)
        self.Replica:Set({ "PathGroups" }, self.PathGroups)

        for pathIndex, path in paths do
            if ExpeditionsInfo:IsPathGroup(self.PathGroups, pathIndex) then
                self:DisablePath(pathIndex)

                -- Only build RelativeGroupPaths on first load
                if self.RelativeGroupPaths[pathIndex] then
                    continue
                end

                local groupName = ExpeditionsInfo:GetGroupFromPath(self.PathGroups, pathIndex)
                local sectionOrigin = groupName and self.CheckpointOrigins[groupName]
                if sectionOrigin then
                    local relativeWaypoints = {}
                    for i, wp in path do
                        relativeWaypoints[i] = sectionOrigin:PointToObjectSpace(wp) --wp - sectionOrigin
                    end
                    self.RelativeGroupPaths[pathIndex] = relativeWaypoints
                else
                    warn(`No section origin found for path {pathIndex} group {tostring(groupName)}`)
                end
            end
        end

        -- Assign raw section points to every registered path for pathIndex in
        -- self.RelativeGroupPaths do local groupName =
        -- ExpeditionsInfo:GetGroupFromPath(self.PathGroups, pathIndex) if not groupName
        -- then continue end local rawPoints = self.RawSectionPoints[groupName] if not
        -- rawPoints then continue end self.PathPlacementPoints[groupName] =
        -- self.PathPlacementPoints[groupName] or {}
        -- self.PathPlacementPoints[groupName][pathIndex] =
        -- self.PathPlacementPoints[groupName][pathIndex] or {} for _, relCF in rawPoints
        -- do table.insert(self.PathPlacementPoints[groupName][pathIndex], relCF) end end

        -- Disable flying paths
        for pathIndex in paths do
            if pathIndex == 14 or pathIndex == 15 then
                self:DisableSummonPath(pathIndex)
            end
        end
    end)

    self.SharedAssetsLoaded:Connect(function(sharedAssets)
        for _, section in sharedAssets.Backgrounds:GetChildren() do
            self.CheckpointOrigins[section.Name] = section:GetPivot()
        end

        local placementParts = CollectionService:GetTagged("GroundPlacement")
        for _, part in placementParts do
            if not part:IsDescendantOf(sharedAssets) then
                continue
            end

            local section = getSectionFromPart(part, sharedAssets.Backgrounds)
            if not section then
                continue
            end

            local sectionOrigin = section:GetPivot()
            local relativeCF = sectionOrigin:ToObjectSpace(part.CFrame)
            self.SectionPlacementParts[section.Name] = self.SectionPlacementParts[section.Name] or {}
            table.insert(self.SectionPlacementParts[section.Name], {
                RelativeCF = relativeCF,
                Size = part.Size
            })

            local laneModels = {}
            for _, child in section:GetChildren() do
                if ExpeditionsInfo:GetPathName(child.Name) then
                    table.insert(laneModels, child)
                end
            end
            print(laneModels)

            self.PathPlacementPoints[section.Name] = self.PathPlacementPoints[section.Name] or {}
            for _, laneModel in laneModels do
                local siblingLanes = {}
                for _, other in laneModels do
                    if other ~= laneModel then
                        table.insert(siblingLanes, other)
                    end
                end

                local points = self:FindPlacementPosition(part, sectionOrigin, siblingLanes)
                self.PathPlacementPoints[section.Name][laneModel.Name] = points
            end

            -- Just store raw points, paths will assign them when PathsLoaded fires local
            -- allPoints = self:FindPlacementPosition(part, sectionOrigin)

            -- self.RawSectionPoints[section.Name] = self.RawSectionPoints[section.Name]
            -- or {} for _, relCF in allPoints do
            -- table.insert(self.RawSectionPoints[section.Name], relCF) end
        end

        self:LoadSectionMetadata(sharedAssets)
        self:ResetPayload()
    end)

    return self
end

function MapClass.ShowPathVisualizer(self: Class)
    return false
end

-- Return's the payload model
function MapClass.GetPayload(self: Class): Model
    return self.Maid.Payload
end

-- Load any payload model into the map
function MapClass.SetPayload(self: Class, payloadName: string?)
    local map = self:GetMap()
    if not map then
        self.MapLoaded:Wait()
        map = self:GetMap()
    end

    local model = AssetLoader:GetAssetModel(payloadName or "DefaultPayload")

    self.Maid.Payload = nil

    local payload = model:Clone()
    payload.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    payload:PivotTo(model:GetPivot().Rotation + map.PayloadOrigin.Position)
    payload.Name = "PayloadModel"
    payload.Parent = map

    self.Maid.Payload = payload

    return payload
end

-- Get the map movement speed
function MapClass.GetPayloadSpeed(self: Class): number
    return self.Replica.Data.Speed
end

function MapClass.RecordSpeedChange(self: Class, speed: number)
    local record = self.Replica.Data.SpeedRecord
    local lastEntry = record[#record]
    if lastEntry and lastEntry.Speed == speed then
        return
    end

    self.Replica:TableInsert({ "SpeedRecord" }, {
        Time = workspace:GetServerTimeNow(),
        Speed = speed
    })
end

function MapClass.ResetSpeedRecord(self: Class)
    self.Replica:Set({ "SpeedRecord" }, {})
end

-- Set how fast the map is 'moving'
function MapClass.SetPayloadSpeed(self: Class, speed: number?)
    local speed = speed or 0
    self:RecordSpeedChange(speed)
    self.Replica:Set({ "SpeedChangedAt" }, workspace:GetServerTimeNow())
    self.Replica:Set({ "Speed" }, speed)

    if speed == 0 then
        self.PendingStopDistance = nil
        self.QueueMaid:DoCleaning()
        local finalDist =
            ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())
        self.Replica:Set({ "AuthoritativeStopDistance" }, finalDist)
    else
        self.Replica:Set({ "AuthoritativeStopDistance" }, nil)
        self:StartQueueHeartbeat()
    end
end

function MapClass.GetPayloadLevel(self: Class): number
    return self.Replica.Data.Level or 0
end

function MapClass.GetPayloadExp(self: Class): number
    return self.Replica.Data.Exp or 0
end

function MapClass.SetPayloadExp(self: Class, amount: number)
    self.Replica:Set({ "Exp" }, amount)
end

function MapClass.SetPayloadLevel(self: Class, amount: number)
    self.Replica:Set({ "Level" }, amount)
end

-- Adds the specified exp amount, leveling up if exp is sufficient. Returns the amount of
-- levels gained
function MapClass.AddExp(self: Class, amount: number): number
    if amount <= 0 then
        return
    end

    local currentExp = self:GetPayloadExp()
    local currentLevel = self:GetPayloadLevel()
    local remainingExp = currentExp + amount

    local levelsGained = 0
    while true do
        local expNeeded = Information.Expeditions:GetPayloadMaxExp(currentLevel)
        if expNeeded <= 0 or remainingExp < expNeeded then
            break
        end
        remainingExp -= expNeeded
        currentLevel += 1
        levelsGained += 1

        self:SetPayloadLevel(currentLevel)
        self.LevelReached:Fire(currentLevel)
    end

    self:SetPayloadExp(remainingExp)
    -- self.LevelsGained += levelsGained

    return levelsGained
end

function MapClass.AddAccumulatedExp(self: Class, amount: number)
    self:AddExp(amount) -- self.AccumulatedExp += amount
end

-- Collect's exp accumulated during gameplay - Return's levels gained
function MapClass.CollectExp(self: Class): number
    local accumulatedExp = self.AccumulatedExp
    self.AccumulatedExp = 0
    return self:AddExp(accumulatedExp)
end

function MapClass.GetUpgrades(self: Class)
    return self.Replica.Data.Upgrades or {}
end

function MapClass.LoadSectionMetadata(self: Class, sharedAssets: Instance)
    local backgrounds = sharedAssets.Backgrounds
    local originPart = sharedAssets.MapOrigin

    self.OriginZ = originPart.Position.Z
    self.OriginCF = originPart.CFrame
    self.SectionMetadata = {}
    self.TemplateNames = {}

    for _, model in backgrounds:GetChildren() do
        local primary = model.PrimaryPart
        if not primary then
            continue
        end

        local size = model:GetAttribute("SectionSize") or primary.Size.Z
        local stopOffset = nil
        local stopPoint = model:FindFirstChild("StopPoint")
        if stopPoint then
            stopOffset = model:GetPivot():PointToObjectSpace(stopPoint.Position).Z
        end

        self.SectionMetadata[model.Name] = {
            Size = size,
            StopOffset = stopOffset
        }

        if string.find(model.Name, "Template") then
            table.insert(self.TemplateNames, model.Name)
        end
    end
    table.sort(self.TemplateNames)
end

function MapClass.PickRandomTemplate(self: Class, seed: number?): string
    if #self.TemplateNames == 0 then
        return "Template1"
    end
    local rng = Random.new(
        seed
            or math.floor(
                ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())
                    + 0.5
            )
    )
    return self.TemplateNames[rng:NextInteger(1, #self.TemplateNames)]
end

function MapClass.EnqueueSection(self: Class, sectionName: string, overrides: {}?): {}?
    local meta = self.SectionMetadata[sectionName]
    if not meta then
        return nil
    end

    local size = meta.Size
    local placementZ = self.VirtualFrontZ + size / 2
    self.VirtualFrontZ = placementZ + size / 2

    local stopDistance = nil
    if meta.StopOffset then
        stopDistance = placementZ + meta.StopOffset - self.OriginZ
    end

    local entry = {
        Id = `{sectionName}_{math.floor(placementZ)}`,
        Name = sectionName,
        PlacementZ = placementZ,
        StopOffset = meta.StopOffset,
        StopDistance = overrides and overrides.StopDistance or stopDistance
    }

    self.Replica:TableInsert({ "SectionQueue" }, entry)
    return entry
end

function MapClass.FillQueueAhead(self: Class, renderDistanceAhead: number?, currentDist: number?)
    local ahead = renderDistanceAhead or 350
    local buffer = ahead + 200
    local currentDist = currentDist
        or ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())

    while (self.VirtualFrontZ - self.OriginZ - currentDist) < buffer do
        self:EnqueueSection(self:PickRandomTemplate())
    end
end

function MapClass.PruneQueueBehind(self: Class, renderDistanceBehind: number?, currentDist: number?)
    local behind = renderDistanceBehind or 750
    local currentDist = currentDist
        or ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())
    local queue = self.Replica.Data.SectionQueue or {}
    local pruneCount = 0

    for _, entry in queue do
        local meta = self.SectionMetadata[entry.Name]
        local size = meta and meta.Size or 0
        local sectionZ = entry.PlacementZ - currentDist
        if sectionZ + size / 2 < self.OriginZ - behind then
            pruneCount += 1
        else
            break
        end
    end

    for _ = 1, pruneCount do
        self.Replica:TableRemove({ "SectionQueue" }, 1)
    end
end

function MapClass.StartQueueHeartbeat(self: Class)
    self.QueueMaid:DoCleaning()

    self.QueueMaid:GiveTask(task.spawn(function()
        while next(self) and self.Replica.Data.Speed > 0 do
            local currentDist =
                ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())

            if self.PendingStopDistance and currentDist >= self.PendingStopDistance then
                local stopDist = self.PendingStopDistance
                self.PendingStopDistance = nil
                -- self:SetPayloadSpeed(0)
                self:RecordSpeedChange(0)
                self.Replica:Set({ "SpeedChangedAt" }, workspace:GetServerTimeNow())
                self.Replica:Set({ "Speed" }, 0)
                self.Replica:Set({ "AuthoritativeStopDistance" }, stopDist)
                break
            end

            self:PruneQueueBehind(nil, currentDist)
            self:FillQueueAhead(nil, currentDist)

            local speed = math.max(self.Replica.Data.Speed or 1, 1)
            task.wait(math.clamp(2 / speed, 0.05, 0.5))
        end
    end))
end

function MapClass.ResetPayload(self: Class)
    self.Replica:Set({ "PayloadStartTime" }, workspace:GetServerTimeNow())
    self.Replica:Set({ "SpeedChangedAt" }, workspace:GetServerTimeNow())
    self.Replica:Set({ "Speed" }, 0)
    self.Replica:Set({ "SpeedRecord" }, {})
    self.Replica:Set({ "PendingSection" }, nil)
    self.Replica:Set({ "SectionQueue" }, {})
    self.Replica:Set({ "AuthoritativeStopDistance" }, nil)
    self.Replica:Set({ "Level" }, 1)
    self.Replica:Set({ "Exp" }, 0)
    self.Replica:Set({ "Upgrades" }, {})

    self.AccumulatedExp = 0
    self.LevelsGained = 0
    self.PendingStopDistance = nil
    self.QueueActive = false
    self.QueueMaid:DoCleaning()

    local checkpointMeta = self.SectionMetadata["Checkpoint"]
    if not checkpointMeta then
        return
    end

    local stopOffset = checkpointMeta.StopOffset or 0
    local checkpointPlacementZ = self.OriginZ - stopOffset
    local backName = self:PickRandomTemplate(0)
    local backMeta = self.SectionMetadata[backName]
    local backSize = backMeta and backMeta.Size or 0

    self.VirtualFrontZ = checkpointPlacementZ - checkpointMeta.Size / 2 - backSize

    self:EnqueueSection(backName)
    self:EnqueueSection("Checkpoint", { StopDistance = 0 })
    self:EnqueueSection(self:PickRandomTemplate(100))
end

function MapClass.SetPayloadWallsCollide(self: Class, enabled: boolean)
    local map = self:GetMap()
    if not map then
        return
    end

    for _, child in map:GetChildren() do
        if child.Name ~= "Wall" then
            continue
        end
        child.CanCollide = enabled
    end
end

function MapClass.SetPendingSection(self: Class, sectionName: string)
    print(
        "SetPendingSection",
        sectionName,
        "VirtualFrontZ=",
        self.VirtualFrontZ,
        "currentDist=",
        ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())
    )

    -- Trim any pre-queued templates that are beyond current render distance so the named
    -- section becomes the next one the client encounters
    local currentDist =
        ExpeditionsInfo:ComputeTraveledDistance(self.Replica.Data.SpeedRecord, workspace:GetServerTimeNow())

    self.Replica:Set({ "PendingSection" }, sectionName)

    for i, entry in self.Replica.Data.SectionQueue or {} do
        print("  queue[" .. i .. "]", entry.Name, "PlacementZ=", entry.PlacementZ, "StopDistance=", entry.StopDistance)
    end

    local renderAhead = 350 -- match client's GetRenderDistanceAhead for this status
    local cutoffZ = self.OriginZ + currentDist + renderAhead

    local queue = self.Replica.Data.SectionQueue or {}
    local trimFrom = nil
    for i = #queue, 1, -1 do
        local entry = queue[i]
        if entry.PlacementZ > cutoffZ and not entry.StopDistance then
            -- This is a template beyond render distance, can trim from here
            trimFrom = i
        else
            break
        end
    end

    if trimFrom then
        -- Remove entries from trimFrom to end and reset VirtualFrontZ
        local keepCount = trimFrom - 1
        for _ = trimFrom, #queue do
            self.Replica:TableRemove({ "SectionQueue" }, keepCount + 1)
        end
        -- Reset VirtualFrontZ to the back edge of the last kept entry local lastKept =
        -- self.Replica.Data.SectionQueue[keepCount] if lastKept then local meta =
        -- self.SectionMetadata[lastKept.Name] local size = meta and meta.Size or 0
        -- self.VirtualFrontZ = lastKept.PlacementZ + size / 2 else

        -- end

        local lastKept = self.Replica.Data.SectionQueue[keepCount]
        if keepCount > 0 and lastKept then
            local meta = self.SectionMetadata[lastKept.Name]
            local size = meta and meta.Size or 0
            self.VirtualFrontZ = lastKept.PlacementZ + size / 2
        else
            -- Entire queue was trimmed — rebase VirtualFrontZ to current travel position
            -- instead of leaving it stale.
            warn(`SetPendingSection: full queue trim, rebasing VirtualFrontZ to {self.OriginZ + currentDist}`)

            self.VirtualFrontZ = self.OriginZ + currentDist
        end
    end

    -- Now enqueue the named section as the next one
    local entry = self:EnqueueSection(sectionName)
    if entry and entry.StopDistance then
        self.PendingStopDistance = entry.StopDistance
    end

    -- Fill templates after the named section
    self:FillQueueAhead(renderAhead, currentDist)
end

-- Reposition nodes based off new section position
function MapClass.ApplyGroupPathsAtPosition(self: Class, sectionCF: CFrame)
    local map = self:GetMap()
    local pathFolder: Folder? = map:FindFirstChild("Paths")
    local paths = table.clone(self:GetRawPaths())
    for pathIndex, relativeWaypoints in self.RelativeGroupPaths do
        local newWaypoints = {}
        for i, relativeWp in relativeWaypoints do
            local newPos = sectionCF:PointToWorldSpace(relativeWp) --relativeWp + sectionWorldPosition
            pathFolder[tostring(pathIndex)][tostring(i)].Position = newPos
            newWaypoints[i] = newPos
        end
        paths[tostring(pathIndex)] = newWaypoints
        self.Replica:Set({ "Paths", pathIndex }, newWaypoints)

        -- Build and set reverse waypoints
        local reverseWaypoints = {}
        local count = #newWaypoints
        for i, wp in newWaypoints do
            reverseWaypoints[count - i + 1] = wp
        end
        self.Replica:Set({ "ReversePaths", pathIndex }, reverseWaypoints)
    end
    -- self.Replica:Set({"Paths"}, paths)

    EnemyUtils:ClearMapCachedValues(self:GetMapID())
    Nodes.CLEAR_ENEMY_CACHE:FireAllClients(self:GetMapID())
end

function MapClass.ClearGroupPaths(self: Class)
    local paths = table.clone(self:GetRawPaths())
    for pathIndex in self.RelativeGroupPaths do
        paths[tostring(pathIndex)] = nil
        self.Replica:Set({ "Paths", pathIndex }, nil)
        self.Replica:Set({ "ReversePaths", pathIndex }, nil)
    end
    -- self.Replica:Set({"Paths"}, paths)

    EnemyUtils:ClearMapCachedValues(self:GetMapID())
    Nodes.CLEAR_ENEMY_CACHE:FireAllClients(self:GetMapID())
end

-- Position placement parts that needs to be in a section loaded from client
function MapClass.ApplyGroupPlacementPartsAtPosition(self: Class, sectionName: string, sectionCF: CFrame)
    self:ClearGroupPlacementParts()

    local map = self:GetMap()
    local parts = self.SectionPlacementParts[sectionName] or {}

    local placementMaid = Maid.new()
    self.Maid.PlacementPartsMaid = placementMaid

    for _, data in parts do
        local worldCF = sectionCF:ToWorldSpace(data.RelativeCF)
        local part = Instance.new("Part")
        part.Size = data.Size
        part.CFrame = worldCF
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = true
        part.Transparency = 1
        part:AddTag("GroundPlacement")
        part.Parent = map
        placementMaid:GiveTask(part)
    end
end

function MapClass.ClearGroupPlacementParts(self: Class)
    self.Maid.PlacementPartsMaid = nil
end

function MapClass.SetDomainData(self: Class) end

function MapClass.FindPlacementPosition(
    self: Class,
    part: BasePart,
    sectionOrigin: CFrame,
    extraExclusions: { Instance }?
): { CFrame }
    local SAMPLE_SPACING = 4
    local partCF = part.CFrame
    local size = part.Size
    local points = {}

    -- Mesh bounding boxes can cover empty space beside curved paths.
    local probe = Instance.new("Part")
    probe.Size = Vector3.new(2, 3, 2)
    probe.Anchored = true
    probe.CanCollide = false
    probe.CanQuery = false
    probe.CanTouch = false
    probe.Transparency = 1
    probe.Parent = part.Parent

    local stepsX = math.max(math.floor(size.X / SAMPLE_SPACING), 1)
    local stepsZ = math.max(math.floor(size.Z / SAMPLE_SPACING), 1)

    local boundingBoxSize = Vector3.new(2, 3, 2) -- avg unit size
    local halfY = boundingBoxSize.Y / 2

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Include
    rayParams.FilterDescendantsInstances = { part.Parent }

    local overlapParams = OverlapParams.new()
    overlapParams.FilterType = Enum.RaycastFilterType.Exclude
    overlapParams.FilterDescendantsInstances = TableUtils.Extend({ part }, extraExclusions or {})

    for x = 0, stepsX do
        for z = 0, stepsZ do
            local localX = -size.X / 2 + (x / stepsX) * size.X
            local localZ = -size.Z / 2 + (z / stepsZ) * size.Z
            local worldPos = partCF:PointToWorldSpace(Vector3.new(localX, 0, localZ))

            -- Raycast down to confirm this point actually lands on the placement part
            local rayOrigin = worldPos + Vector3.new(0, halfY + 1, 0)
            local direction = Vector3.new(0, -(halfY + 2), 0)
            local rayResult = workspace:Blockcast(CFrame.new(rayOrigin), boundingBoxSize, direction, rayParams)

            if rayResult and rayResult.Instance == part then
                local validWorldCF = CFrame.new(rayResult.Position + Vector3.new(0, halfY, 0))

                probe.CFrame = validWorldCF
                local overlapping = workspace:GetPartsInPart(probe, overlapParams)
                if #overlapping > 0 then
                    continue
                end

                local groundCF = CFrame.new(rayResult.Position)
                local relativeCF = sectionOrigin:ToObjectSpace(groundCF) --(validWorldCF)
                table.insert(points, relativeCF)
            end
        end
    end

    probe:Destroy()
    return points
end

return MapClass
