local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptStorage = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PlayerGroupClass = require(ServerStorage.Modules.PlayerGroupClass)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local TableUtil = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local MapDirectory = ServerStorage.Assets.Maps
local replicaToken = ReplicaService.Token("MapData")
local activeMaps = {}
local mapPositions = {}

export type Path = { Vector3 }
export type PathIndex = number | string
export type Paths = { [PathIndex]: Path }
export type MapName = string
export type ActName = string
export type Map = typeof(MapDirectory["FlowerForest"])
export type DomainData = { Name: string, CFrame: CFrame, Duration: number? }

local MapClass = {}
MapClass.__index = MapClass

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        PlayerGroup: PlayerGroupClass.Class,
        SpectatorGroup: PlayerGroupClass.Class,
        TeleportingPlayers: {},
        PersistentPlayers: {},
        LoadedMapName: string?,

        PathDisabled: Signal.Signal<number | string>,
        PathEnabled: Signal.Signal<number | string>,

        ClientTeleportFinished: Signal.Signal<Player>,
        MapLoaded: Signal.Signal<Instance, string>,
        PathsLoaded: Signal.Signal<Paths>,
        SharedAssetsLoaded: Signal.Signal<Instance>,
        PlayerTeleported: Signal.Signal<Player>,
        Maid: Maid.Class
    },
    MapClass
))

function MapClass.new(params: Types.QueueData?, playerGroup: PlayerGroupClass.Class)
    local params = params or {}
    local self: Class = setmetatable({
        PlayerGroup = playerGroup,
        SpectatorGroup = PlayerGroupClass.new({ Replicates = false }),
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                MapID = nil,
                Parameters = params,

                Map = nil,
                DomainData = nil,

                SpawnPartName = "SpawnPart",
                ShowPathVisualizer = true,

                Spectators = {},

                Paths = {},
                ReversePaths = {},
                DisabledPaths = {},
                SummonDisabledPaths = {}
            }
        }),

        LoadedMapName = nil,
        OffsetPosition = nil,
        TeleportingPlayers = {},
        PersistentPlayers = {},

        PathDisabled = Signal.new(),
        PathEnabled = Signal.new(),

        ClientTeleportFinished = Signal.new(),
        MapLoaded = Signal.new(),
        PathsLoaded = Signal.new(),
        SharedAssetsLoaded = Signal.new(),
        PlayerTeleported = Signal.new(),
        Maid = Maid.new()
    }, MapClass)

    local mapId = tostring(self.Replica.Id)
    self.Replica:Set({ "MapID" }, mapId)
    self.PlayerGroup:AddReplica(self.Replica)
    self.SpectatorGroup:AddReplica(self.Replica)

    self:WirePlayerConnections(self.PlayerGroup)
    self:WirePlayerConnections(self.SpectatorGroup)

    for i, v in self do
        if Signal:Is(v) then
            self.Maid:GiveTask(v)
        end
    end

    activeMaps[mapId] = self

    self.Maid:GiveTask(function()
        activeMaps[mapId] = nil
    end)

    self.Maid:GiveTask(function()
        EnemyUtils:ClearMapCachedValues(mapId)
    end)

    self.Maid:GiveTask(Nodes.GAME_VERIFY_NPC:Connect(function(...)
        return self:VerifyMapNPC(...)
    end))

    return self
end

function MapClass.GetMapID(self: Class): string
    return self.Replica.Data.MapID
end

function MapClass.GetParameters(self: Class): Types.QueueData
    return self.Replica.Data.Parameters
end

function MapClass.GetMapName(self: Class): string
    return self.Replica.Data.Parameters.MapName
end

function MapClass.GetActName(self: Class): string
    return self.Replica.Data.Parameters.ActName
end

function MapClass.GetMap(self: Class): Instance
    return self.Replica.Data.Map
end

function MapClass.GetMapPosition(self: Class): Vector3
    return self.OffsetPosition
end

function MapClass.SetParameters(self: Class, parameters: Types.QueueData)
    self.Replica:Set({ "Parameters" }, parameters)
end

function MapClass.SetMap(self: Class, map: Instance?)
    self.Replica:Set({ "Map" }, map)
end

function MapClass.IsLoaded(self: Class): boolean
    return self.Replica.Data.Map ~= nil
end

function MapClass.GetDomainData(self: Class): DomainData?
    return self.Replica.Data.DomainData
end

function MapClass.SetDomainData(self: Class, domainData: DomainData)
    self.Replica:Set({ "DomainData" }, domainData)
end

function MapClass.ResetDomainData(self: Class)
    self.Replica:Set({ "DomainData" }, nil)
end

function MapClass.GetRawPaths(self: Class, isReverse: boolean?)
    return isReverse and self.Replica.Data.ReversePaths or self.Replica.Data.Paths
end

function MapClass.GetPaths(self: Class): Paths?
    local output = {}
    local paths = self.Replica.Data.Paths

    for pathIndex, waypoints in paths do
        if self:IsPathDisabled(pathIndex) then
            continue
        end
        output[pathIndex] = waypoints
    end

    return output
end

function MapClass.GetPathsCount(self: Class): number
    local count = 0
    for i, v in self:GetPaths() do
        count += 1
    end
    return count
end

function MapClass.GetReversePaths(self: Class): Paths
    local output = {}
    local paths = self.Replica.Data.ReversePaths

    for pathIndex, waypoints in paths do
        if self:IsPathDisabled(pathIndex) then
            continue
        end
        output[pathIndex] = waypoints
    end

    return output
end

function MapClass.GetPath(self: Class, pathIndex: PathIndex): Path
    pathIndex = pathIndex or 1

    if typeof(pathIndex) == "number" then
        local paths = pathIndex < 0 and self:GetReversePaths() or self:GetPaths()
        return paths[math.abs(pathIndex)]
    end

    if typeof(pathIndex) == "string" then
        local isReverse = string.find(pathIndex, "REVERSE_")
        local pathName = string.gsub(pathIndex, "REVERSE_", "")

        local paths = isReverse and self:GetReversePaths() or self:GetPaths()
        return paths[pathName]
    end
end

function MapClass.GetRandomPath(self: Class, isSummon: boolean?): Path
    local paths = isSummon and self:GetSummonPaths() or self:GetPaths()
    local keys = {}
    for key in paths do
        table.insert(keys, key)
    end

    if #keys == 0 then
        return nil
    end

    return keys[math.random(1, #keys)]
end

-- Returns the enemy's progress along its path as a 0-1 ratio
function MapClass.GetPathProgressRatio(
    self: Class,
    pathIndex: PathIndex,
    waypointIndex: number,
    pathProgress: number
): number
    local path = self:GetPath(pathIndex)
    if not path then
        return 0
    end
    local totalSegments = #path - 1
    if totalSegments <= 0 then
        return 0
    end
    return ((waypointIndex - 1) + pathProgress) / totalSegments
end

-- Converts a 0-1 ratio back into a waypoint index and segment progress for a given path
function MapClass.GetWaypointFromRatio(self: Class, pathIndex: PathIndex, ratio: number): (number, number)
    local path = self:GetPath(pathIndex)
    if not path or #path < 2 then
        return 1, 0
    end
    local totalSegments = #path - 1
    ratio = math.clamp(ratio, 0, 1)
    local rawSegment = ratio * totalSegments
    local waypointIndex = math.clamp(math.floor(rawSegment) + 1, 1, totalSegments)
    local pathProgress = rawSegment - math.floor(rawSegment)
    return waypointIndex, pathProgress
end

function MapClass.GetSummonPaths(self: Class): Paths
    local output = {}
    for pathIndex, waypoints in self:GetPaths() do
        if self:IsPathDisabled(pathIndex) then
            continue
        end
        if self:IsPathSummonDisabled(pathIndex) then
            continue
        end
        output[pathIndex] = waypoints
    end
    return output
end

function MapClass.GetDisabledPaths(self: Class): Paths
    return self.Replica.Data.DisabledPaths
end

function MapClass.IsPathDisabled(self: Class, pathIndex: number): boolean
    return self.Replica.Data.DisabledPaths[pathIndex] ~= nil
end

function MapClass.DisablePath(self: Class, pathIndex: number)
    self.Replica:Set({ "DisabledPaths", pathIndex }, true)
    self.PathDisabled:Fire(pathIndex)
end

function MapClass.EnablePath(self: Class, pathIndex: number)
    self.Replica:Set({ "DisabledPaths", pathIndex }, nil)
    self.PathEnabled:Fire(pathIndex)
end

function MapClass.GetSummonDisabledPaths(self: Class)
    return self.Replica.Data.SummonDisabledPaths
end

function MapClass.IsPathSummonDisabled(self: Class, pathIndex: number): boolean
    local summonDisabledPaths = self:GetSummonDisabledPaths()
    local pathIndex = typeof(pathIndex) == "number" and math.abs(pathIndex) or pathIndex
    return summonDisabledPaths[pathIndex] ~= nil
end

function MapClass.DisableSummonPath(self: Class, pathIndex: number)
    self.Replica:Set({ "SummonDisabledPaths", pathIndex }, true)
end

function MapClass.EnableSummonPath(self: Class, pathIndex: number)
    self.Replica:Set({ "SummonDisabledPaths", pathIndex }, nil)
end

function MapClass.GetVisualizerPaths(self: Class): Paths
    return self:GetPaths()
end

function MapClass.ShowPathVisualizer(self: Class): boolean
    return self.Replica.Data.ShowPathVisualizer == true
end

function MapClass.AddSpectator(self: Class, player: Player)
    warn("ADDING SPECTATOR: ", player)
    self.SpectatorGroup:AddPlayer(player)
    self.Replica:Set({ "Spectators", player.UserId }, true)
end

function MapClass.RemoveSpectator(self: Class, player: Player)
    warn("REMOVING SPECTATOR:", player)
    self.SpectatorGroup:RemovePlayer(player)
    self.Replica:Set({ "Spectators", player.UserId }, nil)
end

function MapClass.WirePlayerConnections(self: Class, group)
    local characterConnections = {}
    self.Maid:Add(characterConnections)

    self.Maid:GiveTask(group.PlayerAdded:Connect(function(player: Player)
        self:TeleportCharacterToMap(player, true)
        self.PlayerTeleported:Fire(player)

        characterConnections[player] = player.CharacterAdded:Connect(function(character)
            if self.SpectatorGroup:HasPlayer(player) then
                Utils:SetCollisionGroup(character, "Spectator")
            end

            self:TeleportCharacterToMap(player, true)
        end)
    end))

    self.Maid:GiveTask(group.PlayerRemoved:Connect(function(player: Player)
        local character = player.Character
        if character and character.Parent then
            character:SetAttribute("InMap", nil)
        end

        self:RemovePersistentPlayer(player)

        if characterConnections[player] then
            Utils:CleanUp(characterConnections[player])
        end
    end))
end

function MapClass.IsValidPlayer(self: Class, player: Player): boolean
    local players = TableUtil.Extend(self.PlayerGroup:GetPlayers(), self.SpectatorGroup:GetPlayers())

    return table.find(players, player) ~= nil
end

function MapClass.WaitForMap(self: Class)
    local retry = 0
    local maxRetry = 10

    while not self:IsLoaded() do
        if retry >= maxRetry then
            warn(`Unable to find map.`)
            break
        end

        task.wait(0.5)
        retry += 1
    end
end

function MapClass.SendPlayers(self: Class, forceSpawn: boolean?, disableTransition: boolean?)
    for _, player in TableUtil.Extend(self.PlayerGroup:GetPlayers(), self.SpectatorGroup:GetPlayers()) do
        self:TeleportCharacterToMap(player, forceSpawn, disableTransition)
        self.PlayerTeleported:Fire(player)
    end
end

function MapClass.SetPathsFromFolder(self: Class, pathFolder: Folder): Paths
    if not pathFolder then
        return
    end
    local paths = {}
    local reversePaths = {}

    for _, waypointFolder in pathFolder:GetChildren() do
        local pathName = waypointFolder.Name
        local pathIndex = tonumber(pathName) or pathName

        local waypoints = {}
        local reverseWaypoints = {}

        for waypointIndex = 1, #waypointFolder:GetChildren() do
            local waypoint: BasePart? = waypointFolder:FindFirstChild(tostring(waypointIndex))
            assert(waypoint, `Waypoint #{waypointIndex} not found for map {self:GetMapName()}!`)

            table.insert(waypoints, waypoint.CFrame.Position)
            reverseWaypoints[#waypointFolder:GetChildren() - waypointIndex + 1] = waypoint.CFrame.Position
        end

        paths[pathIndex] = waypoints
        reversePaths[pathIndex] = reverseWaypoints
    end

    self.Replica:Set({ "Paths" }, paths)
    self.Replica:Set({ "ReversePaths" }, reversePaths)

    local mapId = self:GetMapID()
    EnemyUtils:ClearMapCachedValues(mapId)
    Nodes.CLEAR_ENEMY_CACHE:FireAllClients(mapId)

    self.PathsLoaded:Fire(paths)
end

function MapClass.LoadPaths(self: Class): Paths
    local currentPaths = self:GetPaths()

    if not next(currentPaths) and self:IsLoaded() then
        local map = self:GetMap()
        local pathFolder: Folder? = map:FindFirstChild("Paths")
        if pathFolder then
            self:SetPathsFromFolder(pathFolder)
        else
            warn(`Unable to find Paths for map {self:GetMapName()}`)
        end
    end
    return currentPaths
end

function MapClass.ClearPaths(self: Class)
    self.Replica:Set({ "Paths" }, {})
    self.Replica:Set({ "ReversePaths" }, {})
    self.Replica:Set({ "DisabledPaths" }, {})
    self.Replica:Set({ "SummonDisabledPaths" }, {})
    local mapId = self:GetMapID()
    EnemyUtils:ClearMapCachedValues(mapId)
    Nodes.CLEAR_ENEMY_CACHE:FireAllClients(mapId)
end

function MapClass.GetUnusedPosition(self: Class): (number, Vector3)
    local index = 0
    repeat
        index += 1
    until not mapPositions[index]

    local currentDistance = 0
    local totalPointsBeforeDistance = 0

    while totalPointsBeforeDistance + (currentDistance + 1) < index do
        totalPointsBeforeDistance = totalPointsBeforeDistance + (currentDistance + 1)
        currentDistance = currentDistance + 1
    end

    local pointOffset = index - totalPointsBeforeDistance - 1
    local x = currentDistance - pointOffset
    local y = pointOffset

    return index, Vector3.new((x + 1) * 3000, 2000, (y + 1) * 3000)
end

function MapClass.LoadMap(self: Class): Map
    local mapName = self:GetMapName()
    local actName = self:GetActName()
    local map = self:GetMap()

    if self.LoadedMapName ~= mapName then
        local mapToLoad = AssetLoader:GetMapModel(mapName)
        if not mapToLoad then
            warn(`Unable to find map {mapName}!`)
            return
        end

        local mapMaid = Maid.new()
        self.Maid.Map = mapMaid

        for _, player in TableUtil.Extend(self.PlayerGroup:GetPlayers(), self.SpectatorGroup:GetPlayers()) do
            local character = player.Character
            if character then
                character:SetAttribute("InMap", nil)
            end
        end

        map = mapToLoad:Clone()
        mapMaid:GiveTask(map)

        -- Move map to allocated position
        local index, position = self:GetUnusedPosition()
        local tempModel = Instance.new("Model")
        tempModel.PrimaryPart = tempModel:FindFirstChildOfClass("BasePart")
        map.Parent = tempModel

        local mapPivot = tempModel:GetPivot()
        local terrainRegion = map:FindFirstChildOfClass("TerrainRegion")
        local fractionalOffset = terrainRegion and terrainRegion:FindFirstChild("FractionalOffset")
        local offset = fractionalOffset and fractionalOffset.Value or Vector3.zero
        local adjustedPosition = position + offset

        -- A saved terrain origin stays fixed when edits change the map's bounds.
        local terrainOrigin = terrainRegion and terrainRegion:FindFirstChild("SourceOrigin")
        local translation = if terrainOrigin and terrainOrigin:IsA("Vector3Value")
            then position - terrainOrigin.Value
            else adjustedPosition - mapPivot.Position
        local pivotCFrame = mapPivot + translation
        tempModel:PivotTo(pivotCFrame)

        mapPositions[index] = self
        mapMaid:GiveTask(function()
            mapPositions[index] = nil
        end)

        map.Name = "Map"
        map.Parent = workspace

        local sharedMapAssets = map:FindFirstChild("SharedMapAssets")
        if sharedMapAssets then
            self.SharedAssetsLoaded:Fire(sharedMapAssets, map)
            sharedMapAssets.Parent = ReplicatedStorage
            mapMaid:Add(sharedMapAssets)
        end

        tempModel:Destroy()

        self:SetMap(map)
        self:LoadRubberDuckies()
        self:AddTerrain(position)
        self:WirePersistentPlayers()

        mapMaid:GiveTask(function()
            self:ClearTerrain(position)
        end)

        self.LoadedMapName = mapName
        self.OffsetPosition = position
        self.MapLoaded:Fire(map, mapName)

        self.Loaded = true
    end

    if actName and map:FindFirstChild(actName) then
        self.Replica:Set({ "SpawnPartName" }, actName)
    else
        self.Replica:Set({ "SpawnPartName" }, "SpawnPart")
    end

    self:ClearPaths()
    self:LoadPaths()

    return map
end

-- Maps with a RubberDuckies folder get Misc RubberDucky cloned onto each spawn marker.
function MapClass.LoadRubberDuckies(self: Class)
    local parameters = self:GetParameters()
    local duckiezConfig = Information.Events.CreatorSpotlight.Duckiez
    local eligibleGamemodes = duckiezConfig and duckiezConfig.Gamemodes
    if not parameters or not eligibleGamemodes or not table.find(eligibleGamemodes, parameters.Gamemode) then
        return
    end
    local map = self:GetMap()
    if not map then
        return
    end

    local rubberDuckies = map:FindFirstChild("RubberDuckies")
    if not rubberDuckies then
        return
    end

    local duckyTemplate = AssetLoader:GetAsset("RubberDucky", nil, "Misc")
    if not duckyTemplate then
        -- GetAsset is a one-shot lookup; wait briefly if Misc is still streaming the
        -- ducky in.
        local miscFolder = ServerStorage.Assets:FindFirstChild("Misc")
        if miscFolder then
            duckyTemplate = miscFolder:WaitForChild("RubberDucky", 10)
        end
    end

    if not duckyTemplate or not duckyTemplate:IsA("BasePart") then
        warn(`no Misc asset RubberDucky for map RubberDuckies`)
        return
    end

    for _, spawnLocation in rubberDuckies:GetChildren() do
        if not spawnLocation:IsA("BasePart") then
            continue
        end

        local rubberDucky = duckyTemplate:Clone()
        rubberDucky.Name = spawnLocation.Name
        rubberDucky.Anchored = true
        rubberDucky:PivotTo(spawnLocation:GetPivot())
        rubberDucky.Parent = rubberDuckies
        spawnLocation:Destroy()
    end
end

-- This loads a secondary map that gets merged into the main map loaded.
-- > SpawnPart will be moved under the main map file, renamed to `{mapId}SpawnPart` The
-- > path folders will all be reparented under the main paths folder The ground instances
-- > will be reparented under the main ground model This is used in boss rush for example,
-- > where we load in a secondary map to play.
function MapClass.LoadSecondaryMap(self: Class, mapId: string, map: Folder): Map?
    local spawnPart = map:FindFirstChild("SpawnPart")
    local paths = map:FindFirstChild("Paths")
    local ground = map:FindFirstChild("Ground")

    self:UnloadSecondaryMap(mapId)

    local currentMap = self:GetMap()
    if not currentMap then
        return
    end

    local mapMaid = Maid.new()
    self.Maid[mapId] = mapMaid

    local index, position = self:GetUnusedPosition()

    local tempModel = Instance.new("Model")
    tempModel.PrimaryPart = tempModel:FindFirstChildOfClass("BasePart")
    map.Parent = tempModel

    local mapPivot = tempModel:GetPivot()
    local terrainRegion = map:FindFirstChildOfClass("TerrainRegion")
    local fractionalOffset = terrainRegion and terrainRegion:FindFirstChild("FractionalOffset")
    local offset = fractionalOffset and fractionalOffset.Value or Vector3.zero
    local adjustedPosition = position + offset

    local pivotCFrame = CFrame.new(adjustedPosition) * CFrame.Angles(mapPivot:ToEulerAnglesXYZ())
    tempModel:PivotTo(pivotCFrame)

    mapPositions[index] = self
    mapMaid:GiveTask(function()
        mapPositions[index] = nil
    end)

    spawnPart.Name = `{mapId}SpawnPart`
    spawnPart.Parent = currentMap
    map.Name = mapId
    map.Parent = currentMap

    local pathChildren = paths and paths:GetChildren()
    local groundChildren = ground and ground:GetChildren()

    Utils:ReparentInstances(pathChildren, currentMap.Paths)
    Utils:ReparentInstances(groundChildren, currentMap.Ground)

    mapMaid:GiveTask(map)
    mapMaid:GiveTask(spawnPart)
    for _, inst in pathChildren do
        mapMaid:GiveTask(inst)
    end
    for _, inst in groundChildren do
        mapMaid:GiveTask(inst)
    end

    -- Initialize new pathing
    self:SetPathsFromFolder(currentMap.Paths)

    return map
end

function MapClass.UnloadSecondaryMap(self: Class, mapId: string)
    if not self.Maid[mapId] then
        return
    end
    self.Maid[mapId] = nil

    local currentMap = self:GetMap()
    local pathFolder = currentMap and currentMap:FindFirstChild("Paths")
    if pathFolder then
        self:SetPathsFromFolder(pathFolder)
    end
end

function MapClass.UnloadMap(self: Class)
    self.LoadedMapName = nil
    self.Maid.Map = nil
    self:SetMap(nil)
    self:ClearPaths()
end

function MapClass.VerifyMapNPC(self: Class, npcInfo: {}, spawnPart: BasePart): (boolean, string?)
    local map = self:GetMap()
    if not map then
        return false, "Map not found"
    end

    if not spawnPart:IsDescendantOf(map) then
        return false, "Not part of map"
    end

    if npcInfo.QueueData then
        local parameters = self:GetParameters()
        for prop, value in npcInfo.QueueData do
            if parameters[prop] ~= value then
                return false, "Does not match QueueData"
            end
        end
    end

    return true
end

function MapClass.WirePersistentPlayers(self: Class)
    for _, group in { self.PlayerGroup, self.SpectatorGroup } do
        for _, player in group:GetPlayers() do
            self:AddPersistentPlayer(player)
        end

        local added = group.PlayerAdded:Connect(function(player)
            self:AddPersistentPlayer(player)
        end)
        self.Maid.Map:Add(added)

        local removed = group.PlayerRemoved:Connect(function(player)
            self:RemovePersistentPlayer(player)
        end)
        self.Maid.Map:Add(removed)
    end

    self.Maid.Map:Add(function()
        for _, player in self.PersistentPlayers do
            self:RemovePersistentPlayer(player)
        end
    end)
end

function MapClass.AddPersistentPlayer(self: Class, player: Player)
    local map = self:GetMap()
    if not map or not map.Parent then
        return
    end
    if not player or not player.Parent then
        return
    end
    if table.find(self.PersistentPlayers, player) then
        return
    end

    for _, descendant: Model in map:GetDescendants() do
        if descendant:IsA("Model") and descendant.ModelStreamingMode == Enum.ModelStreamingMode.PersistentPerPlayer then
            descendant:AddPersistentPlayer(player)
        end
    end

    table.insert(self.PersistentPlayers, player)
end

function MapClass.RemovePersistentPlayer(self: Class, player: Player)
    local map = self:GetMap()
    if not map or not map.Parent then
        return
    end
    if not player or not player.Parent then
        return
    end

    local index = table.find(self.PersistentPlayers, player)
    if not index then
        return
    end

    for _, descendant: Model in map:GetDescendants() do
        if descendant:IsA("Model") and descendant.ModelStreamingMode == Enum.ModelStreamingMode.PersistentPerPlayer then
            descendant:RemovePersistentPlayer(player)
        end
    end

    table.remove(self.PersistentPlayers, index)
end

function MapClass.AddTerrain(self: Class, position: Vector3)
    local map = self:GetMap()
    local terrainRegion = map and map:FindFirstChildOfClass("TerrainRegion")

    if terrainRegion then
        local centerCell = workspace.Terrain:WorldToCell(position)
        local center = Vector3int16.new(centerCell.X, centerCell.Y, centerCell.Z)
        local half = Vector3int16.new(
            math.floor(terrainRegion.SizeInCells.X / 2),
            math.floor(terrainRegion.SizeInCells.Y / 2),
            math.floor(terrainRegion.SizeInCells.Z / 2)
        )
        workspace.Terrain:PasteRegion(terrainRegion, center - half, true)
    end
end

function MapClass.ClearTerrain(self: Class, position: Vector3)
    local terrainRegion = ServerScriptStorage.GameSystems.Gameplay.ServerGameplay.MapClass.EmptyRegion
    local centerCell = workspace.Terrain:WorldToCell(position)
    local center = Vector3int16.new(centerCell.X, centerCell.Y, centerCell.Z)
    local half = Vector3int16.new(
        math.floor(terrainRegion.SizeInCells.X / 2),
        math.floor(terrainRegion.SizeInCells.Y / 2),
        math.floor(terrainRegion.SizeInCells.Z / 2)
    )

    workspace.Terrain:PasteRegion(terrainRegion, center - half, true)
end

function MapClass.GetLightingConfig(self: Class)
    local map = self:GetMap()
    return map and map:FindFirstChild("LightingConfig")
end

function MapClass.GetSpawnPartName(self: Class)
    return self.Replica.Data.SpawnPartName
end

function MapClass.RetryTeleportAsync(self: Class, player: Player, spawnPart: BasePart, maxTime: number?): thread
    local startTime = tick()
    local character = player.Character or player.CharacterAdded:Wait()
    character:PivotTo(spawnPart.CFrame)

    local thread = task.spawn(function()
        while tick() - startTime < (maxTime or 5) do
            character:PivotTo(spawnPart.CFrame)

            local characterPosition = character:GetPivot().Position
            local goalPosition = spawnPart.CFrame.Position
            local magnitude = (characterPosition - goalPosition).Magnitude
            if magnitude <= 1 then
                break
            end
            task.wait()
        end
    end)

    return thread
end

function MapClass.WaitForGround(self: Class, player: Player, maxTime: number?)
    local startTime = tick()
    local character = player.Character or player.CharacterAdded:Wait()

    local rootPart = character.PrimaryPart
    rootPart.Anchored = true

    local map = self:GetMap()
    local _groundModel = map:WaitForChild("Ground", maxTime or 5)

    rootPart.Anchored = false
end

function MapClass.IsTeleportRequested(self: Class, player: Player): boolean
    return self.TeleportingPlayers[player]
end

function MapClass.RequestTeleport(self: Class, player: Player, goalCFrame: CFrame)
    local map = self:GetMap()
    local mapId = self:GetMapID()
    Nodes.MAP_TELEPORT_PLAYER_CLIENT:FireClient(player, map, goalCFrame, mapId)
    self.TeleportingPlayers[player] = true
end

function MapClass.ClientTeleport(
    self: Class,
    player: Player,
    goalCFrame: CFrame,
    disableTransition: boolean?
): Maid.Class
    -- print("called here", self, player, goalCFrame)

    local teleportMaid = Maid.new()
    self.Maid.Map[`ClientTeleport_{player.Name}`] = teleportMaid

    teleportMaid:GiveTask(task.spawn(function()
        local maxTime = 20
        local transitionDuration = 0.6
        local startTime = tick()

        local map = self:GetMap()
        local mapName = self:GetMapName()
        local mapId = self:GetMapID()
        local transitionCleanup

        if not disableTransition then
            if player:GetAttribute("CloseJoinScreen") then
                local playerClass = self.PlayerGroup.PlayerClasses[player]
                    or self.SpectatorGroup.PlayerClasses[player]
                    or PlayerClasses[player]
                -- A nil class here (player still loading) must not error out this thread:
                -- the SetAttribute below is what closes the join screen, and dying before
                -- it leaves the player on black.
                if playerClass then
                    teleportMaid:GiveTask(playerClass:PromptScreenTransition({
                        Duration = transitionDuration,
                        QueueData = self.Replica.Data.Parameters
                    }))
                end
            end
            player:SetAttribute("CloseJoinScreen", true)
        end
        task.wait(transitionDuration)

        -- Handle response
        local _maxMagnitude = 10
        local connection = nil
        local thread = nil

        local function closeConnection()
            self.TeleportingPlayers[player] = nil

            -- cleanup connection
            if connection then
                connection:Disconnect()
                connection = nil
            end

            -- cleanup deadline thread
            if thread then
                pcall(task.cancel, thread)
                thread = nil
            end

            -- cleanup transition
            if transitionCleanup then
                transitionCleanup()
                transitionCleanup = nil
            end
        end

        connection = self.ClientTeleportFinished:Connect(function(sentPlayer)
            if not connection or player ~= sentPlayer then
                return
            end
            connection:Disconnect()
            closeConnection()
        end)
        teleportMaid:GiveTask(connection)

        thread = task.spawn(function()
            task.wait(maxTime)
            closeConnection()
        end)
        teleportMaid:GiveTask(thread)

        self:RequestTeleport(player, goalCFrame)
        self.Maid:Add(closeConnection)
    end))

    return teleportMaid
end

function MapClass.GetSpawnPart(self: Class): BasePart?
    local map = self:GetMap()
    local spawnPartName = self:GetSpawnPartName()
    return map:FindFirstChild(spawnPartName, true)
end

function MapClass.RequestStreaming(self: Class, player: Player, position: Vector3)
    local success, result = pcall(function()
        player:RequestStreamAroundAsync(position)
    end)

    if not success then
        warn(result)
    end
end

function MapClass.TeleportCharacterToSpawn(
    self: Class,
    player: Player,
    forceSpawn: boolean?,
    disableTransition: boolean?
): boolean?
    if not self:IsLoaded() then
        self:WaitForMap()
    end
    if not self:IsLoaded() then
        warn("Map never loaded, aborting tp")
        return false
    end

    -- local map = self:GetMap()
    local mapID = self:GetMapID()
    local mapName = self:GetMapName()

    local spawnPart: BasePart = self:GetSpawnPart()

    if not spawnPart then
        warn(`Unable to find map SpawnPart for map {mapName}!`)
        return false
    end

    local playerClass = self.PlayerGroup.PlayerClasses[player]
        or self.SpectatorGroup.PlayerClasses[player]
        or PlayerClasses[player]
    local character = Utils:GetValidCharacter(player)

    if not character then
        return
    end
    self:RequestStreaming(player, spawnPart.Position)
    self.Replica:FireClient(player, "ResetDomain")

    if forceSpawn or character:GetAttribute("InMap") ~= mapID then
        self:ClientTeleport(player, spawnPart.CFrame, disableTransition)
        character:SetAttribute("InMap", mapID)
    end

    return true
end

function MapClass.GetLightingPreset(self: Class) end

function MapClass.TeleportCharacterToMap(self: Class, player: Player, forceSpawn: boolean?, disableTransition: boolean?)
    if not self:IsLoaded() then
        self:WaitForMap()
    end
    if not self:IsLoaded() then
        return warn("Map never loaded, aborting tp")
    end

    local map = self:GetMap()
    local mapName = self:GetMapName()
    local success = self:TeleportCharacterToSpawn(player, forceSpawn, disableTransition)

    if success then
        -- // Ligting setup
        Nodes.MAP_LOAD_SETTINGS:FireClient(player, mapName, map)

        -- We need this to destroy map effect
        self.Maid.Teleport = function()
            Nodes.MAP_LOAD_SETTINGS:FireClient(player, "Lobby")
        end
    else
        warn(`Unable to teleport player:`, player.Name)
    end
end

function MapClass.DoesMapExist(self: Class, mapName: string?): boolean
    return MapDirectory:FindFirstChild(mapName) ~= nil
end

function MapClass.Destroy(self: Class)
    self.Maid:Destroy()
    if self.SpectatorGroup then
        self.SpectatorGroup:Destroy()
    end
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

Nodes.MAP_TELEPORT_PLAYER_CLIENT:Connect(function(player: Player, mapId: string)
    if typeof(mapId) ~= "string" then
        return
    end
    if not utf8.len(mapId) then
        return
    end

    local mapClass = activeMaps[mapId]
    if not mapClass then
        return
    end
    if not mapClass:IsValidPlayer(player) then
        return
    end
    if not mapClass:IsTeleportRequested(player) then
        return
    end
    mapClass.ClientTeleportFinished:Fire(player)
end)

Nodes.GET_MAP_CLASS:IgnoreClient()
Nodes.GET_MAP_CLASS:Connect(function(mapId: string)
    return activeMaps[mapId]
end)

Nodes.GET_MAP_REPLICA:IgnoreClient()
Nodes.GET_MAP_REPLICA:Connect(function(mapId: string)
    local mapClass = activeMaps[mapId]
    if mapClass then
        return mapClass.Replica
    end
end)

Nodes.GET_MAP:IgnoreClient()
Nodes.GET_MAP:Connect(function(mapId: string)
    local mapClass = activeMaps[mapId]
    if mapClass then
        return mapClass:GetMap()
    end
end)

return MapClass
