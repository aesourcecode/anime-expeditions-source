local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Table = require(script:WaitForChild("Table"))
local Network = require(script:WaitForChild("Network"))
local Signal = require(script:WaitForChild("Signal"))
local InstanceCache = require(script:WaitForChild("InstanceCache"))
local PacketSerializer = require(script:WaitForChild("PacketSerializer"))
local Schema = require(script:WaitForChild("Schema"))
local AssetBeacon = require(script:WaitForChild("AssetBeacon"))

local IsServer = RunService:IsServer()
local NetworkEvent = (IsServer and Network.Server or Network.Client)["_updateNode"] :: Network.ServerEvent
local MapNetworkEvent = (IsServer and Network.Server or Network.Client)["_updateNodeMap"] :: Network.ServerEvent
local ArgumentGuard = require(script:WaitForChild("ArgumentGuard"))

local MAP_ENUMS = {
    [1] = "NewPlayerMap",
    NewPlayerMap = 1,
    [2] = "SetPlayerMap",
    SetPlayerMap = 2,
    [3] = "SetPlayerMapValues",
    SetPlayerMapValues = 3,
    [4] = "DestroyPlayerMap",
    DestroyPlayerMap = 4,
    [5] = "TableRemovePlayerMap",
    TableRemovePlayerMap = 5,
    [6] = "TableInsertPlayerMap",
    TableInsertPlayerMap = 6
}

local Path = {}

function Path.set(dictionary: { [string]: any }, path: { string }, value: any): boolean
    for i = 1, #path - 1 do
        local key = path[i]
        if dictionary[key] ~= nil then
            dictionary = dictionary[key]
        else
            return false
        end
    end
    dictionary[path[#path]] = value
    return true
end

function Path.get(dictionary: { [string]: any }, path: { string }): any?
    for _, key in path do
        if dictionary[key] ~= nil then
            dictionary = dictionary[key]
        else
            return
        end
    end
    return dictionary
end

local function OnPlayerAdded(callback: (player: Player) -> ()): RBXScriptConnection
    for _, player in Players:GetPlayers() do
        task.spawn(callback, player)
    end
    return Players.PlayerAdded:Connect(callback)
end

local function OnPlayerRemoving(callback: (player: Player) -> ()): RBXScriptConnection
    return Players.PlayerRemoving:Connect(callback)
end

local function _ReadSerializedPacket(serialMap, enumMap, ...)
    local args = { ... }
    local stringTable = args[2] or {}
    local bitPacket = args[1]

    local deserializer = PacketSerializer.new(enumMap or nil)
    deserializer:Set(bitPacket, stringTable)

    local e = {}
    for _, t in serialMap do
        table.insert(e, deserializer:Read(t))
    end

    return e
end

local function _WriteSerializedPacket(serialMap, enumMap, ...)
    local args = { ... }
    local serializer = PacketSerializer.new(enumMap or nil)
    for i, t in serialMap do
        serializer:Write(args[i], t)
    end
    local packedBits, stringTable = serializer:Get()
    return { packedBits, stringTable }
end

local _nodeContainer = {}
local Nodes = {} :: { [any]: NodePoint }
local ActionTypes = {
    Fire = 1,
    Set = 2
}

local NodePoint = {}
export type MapListenTypes = "Value" | "NewValue" | "TopLevelChange" | "EntireMap"
export type NodePoint = typeof(NodePoint) & {
    Signal: Signal.Signal<>,
    _signalCallbacks: { (...any?) -> ...any? }
}

local function GetNode(_, index: any): NodePoint
    return _nodeContainer[index] or NodePoint.new(index)
end

NodePoint.__index = NodePoint

function NodePoint.new(id: any): NodePoint
    local self = setmetatable({}, NodePoint)
    if typeof(id) == "Instance" then
        InstanceCache:AddCleanTask(id, function()
            self.Storage = nil
            table.clear(self)
        end)
    end
    self.Identifier = id
    self.Signal = Signal.new()
    self._valueChangedSignal = Signal.new()
    self._requestSignal = Signal.new()
    self.Storage = nil :: any
    self.PlayerStorage = {}
    self.PlayerMaps = {}
    self._signalCallbacks = {}
    self._newPlayerMapSignal = Signal.new()
    self._setPlayerMapSignal = Signal.new()
    self._destroyPlayerMapSignal = Signal.new()
    _nodeContainer[id] = self
    return self
end
function NodePoint:Destroy()
    _nodeContainer[self.Identifier] = nil
end
function NodePoint.ConnectToPlayerAttribute(self: NodePoint, attribute: string, skipStarterFire: boolean?)
    assert(IsServer == false, "InitToPlayerAttribute can only be ran on client")
    if skipStarterFire ~= true then
        self.Signal:Fire(Players.LocalPlayer:GetAttribute(attribute))
    end
    return Players.LocalPlayer:GetAttributeChangedSignal(attribute):Connect(function()
        self.Signal:Fire(Players.LocalPlayer:GetAttribute(attribute))
    end)
end
function NodePoint.AwaitPlayerEvent(self: NodePoint, player: Player | { Player }, timeout: number?)
    assert(IsServer, "AwaitPlayerEvent can only be ran on server")

    local isMultiplePlayers = type(player) == "table"
    if isMultiplePlayers then
        local result = {}
        local joined = 0
        local conn: Signal.Connection
        conn = self:Connect(function(p, ...)
            if table.find(player, p) then
                joined += 1
                result[p] = { ... }
            end
        end)

        local start = os.clock()

        while joined < #player do
            if timeout then
                if math.abs(start - os.clock()) >= timeout then
                    break
                end
            end
            task.wait()
        end

        conn:Disconnect()
        if result then
            if joined < #player then
                return false
            else
                return result
            end
        end
    else
        local result = false
        local conn: Signal.Connection
        conn = self:Connect(function(p, ...)
            if player == p then
                result = { ... }
            end
        end)

        local start = os.clock()

        while result == false and player.Parent ~= nil do
            if timeout then
                if math.abs(start - os.clock()) >= timeout then
                    break
                end
            end
            task.wait()
        end

        conn:Disconnect()
        if result then
            return unpack(result)
        end
    end
end
function NodePoint._transformNetworkArgs(self: NodePoint, ...)
    if self._serialMap ~= nil then
        return _WriteSerializedPacket(self._serialMap, self._serialEnumMap or false, ...)
    else
        return { ... }
    end
end
function NodePoint.Fire(self: NodePoint, ...)
    self.Signal:Fire(...)
    if IsServer then
        NetworkEvent:PostAll(self.Identifier, ActionTypes.Fire, unpack(self:_transformNetworkArgs(...)))
    else
        local sanitizedArgs = ArgumentGuard.Sanitize({ ... }, self.Identifier)
        NetworkEvent:Post(self.Identifier, unpack(self:_transformNetworkArgs(unpack(sanitizedArgs))))
    end
end
function NodePoint.FireSelf<Args...>(self: NodePoint, ...: Args...)
    self.Signal:Fire(...)
end
function NodePoint.InvokeSelf(self: NodePoint, ...): ...any?
    local callback = self._signalCallbacks[#self._signalCallbacks]
    local start = os.clock()
    if not callback then
        repeat
            task.wait()
            callback = self._signalCallbacks[#self._signalCallbacks]
        until callback or os.clock() - start > 999
    end
    assert(callback, `Callback not found for {self.Identifier}`)
    return callback(...)
end
function NodePoint.TryInvokeSelf(self: NodePoint, ...): ...any?
    local callback = self._signalCallbacks[#self._signalCallbacks]
    if not callback then
        return nil
    end
    return callback(...)
end

function NodePoint.InvokeSelfForPlayer(self: NodePoint, ...): ...any?
    for _, callback in self._signalCallbacks do
        local result = callback(...)
        if result ~= nil then
            return result
        end
    end
    return nil
end

function NodePoint.FireServer(self: NodePoint, ...)
    assert(IsServer == false, "Unable to FireServer on Server")

    local sanitizedArgs = ArgumentGuard.Sanitize({ ... }, self.Identifier)
    NetworkEvent:Post(self.Identifier, unpack(self:_transformNetworkArgs(unpack(sanitizedArgs))))
end
function NodePoint.FireClient(self: NodePoint, player: Player, ...)
    assert(IsServer, "Unable to FireClient on Client")
    NetworkEvent:Post(player, self.Identifier, ActionTypes.Fire, unpack(self:_transformNetworkArgs(...)))
end
function NodePoint.FireAllClients(self: NodePoint, ...)
    assert(IsServer, "Unable to FireAllClients on Client")
    NetworkEvent:PostAll(self.Identifier, ActionTypes.Fire, unpack(self:_transformNetworkArgs(...)))
end
function NodePoint.FireClientPriority(self: NodePoint, player: Player, ...)
    assert(IsServer, "Unable to FireClient on Client")
    NetworkEvent:PostPriority(player, self.Identifier, ActionTypes.Fire, unpack(self:_transformNetworkArgs(...)))
end
function NodePoint.FireClientInSequence(self: NodePoint, player: Player, ...)
    assert(IsServer, "Unable to FireClient on Client")
    NetworkEvent:PostSequence(player, self.Identifier, ActionTypes.Fire, unpack(self:_transformNetworkArgs(...)))
end
function NodePoint.FireInSequence(self: NodePoint, ...)
    assert(IsServer, "Unable to FireClient on Client")
    NetworkEvent:PostAllSequence(self.Identifier, ActionTypes.Fire, unpack(self:_transformNetworkArgs(...)))
end

local function updateMap(pData, path, val)
    local oldMap = Table.Copy(pData, true)
    local originalMap = pData
    for i = 1, #path - 1 do
        pData = pData[path[i]]
    end
    local k = path[#path]
    local old = pData[k]
    pData[k] = val
    local changed = Table.DeepCompare(oldMap, originalMap) == false
    return old, changed, oldMap
end
local function tableInsertMap(pData, path, val)
    local oldMap = Table.Copy(pData, true)
    local originalMap = pData
    for i = 1, #path - 1 do
        pData = pData[path[i]]
    end
    local k = path[#path]
    local old = pData[k]
    table.insert(pData, val)
    local changed = true
    return old, changed, oldMap
end
local function tableRemoveMap(pData, path, val)
    local oldMap = Table.Copy(pData, true)
    local originalMap = pData
    for i = 1, #path - 1 do
        pData = pData[path[i]]
    end
    local k = path[#path]
    local old = pData[k]
    table.remove(pData, val)

    local changed = true
    return old, changed, oldMap
end
local function updateMapValues(pData, path, values)
    local oldMap = Table.Copy(pData, true)
    local originalMap = pData
    for i = 1, #path - 1 do
        pData = pData[path[i]]
    end
    local k = path[#path]
    for key, value in values do
        if k ~= nil then
            pData[k][key] = value
        else
            pData[key] = value
        end
    end
    local changed = Table.DeepCompare(oldMap, originalMap) == false
    return changed, oldMap
end

local function _handleMaps()
    if IsServer then
        return
    end

    MapNetworkEvent:Listen(function(id: any, actionNumb: number, meta1, meta2: unknown): ...any
        local action = MAP_ENUMS[actionNumb]
        local node = Nodes[id]

        if node._pendingMapOps == nil then
            node._pendingMapOps = {}
        end

        if action == "TableInsertPlayerMap" then
            if node.MyMap == nil then
                table.insert(node._pendingMapOps, function()
                    local path, val = meta1, meta2
                    local newData: any? = Path.get(node.MyMap, path)
                    local index = #newData + 1
                    newData[index] = val
                    table.insert(path, index)
                    node._setPlayerMapSignal:Fire(path, val)
                end)
                return
            end
            local path, val = meta1, meta2

            local newData: any? = Path.get(node.MyMap, path)
            local index = #newData + 1

            newData[index] = val
            table.insert(path, index)

            node._setPlayerMapSignal:Fire(path, val)
        end
        if action == "TableRemovePlayerMap" then
            if node.MyMap == nil then
                table.insert(node._pendingMapOps, function()
                    local path, val = meta1, meta2
                    local newData: any? = Path.get(node.MyMap, path)
                    table.remove(newData, val)
                    table.insert(path, val)
                    node._setPlayerMapSignal:Fire(path, nil)
                end)
                return
            end
            local path, val = meta1, meta2
            local newData: any? = Path.get(node.MyMap, path)

            table.remove(newData, val)
            table.insert(path, val)
            node._setPlayerMapSignal:Fire(path, nil)
        end
        if action == "NewPlayerMap" then
            node.MyMap = meta1
            node._newPlayerMapSignal:Fire(meta1)

            if #node._pendingMapOps > 0 then
                for _, op in node._pendingMapOps do
                    op()
                end

                node._pendingMapOps = nil
            end
        elseif action == "SetPlayerMap" then
            if node.MyMap == nil then
                table.insert(node._pendingMapOps, function()
                    local path, val = meta1, meta2
                    local oldVal, changed, oldMap = updateMap(node.MyMap, path, val)
                    if changed then
                        node._setPlayerMapSignal:Fire(path, val, oldVal, oldMap)
                    end
                end)
                return
            end
            local path, val = meta1, meta2
            local oldVal: nil, changed: boolean, oldMap: nil = updateMap(node.MyMap, path, val)
            if changed then
                node._setPlayerMapSignal:Fire(path, val, oldVal, oldMap)
            end
        elseif action == "SetPlayerMapValues" then
            if node.MyMap == nil then
                table.insert(node._pendingMapOps, function()
                    local path, values: unknown = meta1, meta2

                    local changed: boolean, oldMap = updateMapValues(node.MyMap, path, values)

                    if changed then
                        local oldData: any? = Path.get(oldMap, path)
                        local newData: any? = Path.get(node.MyMap, path)

                        node._setPlayerMapSignal:Fire(path, newData, oldData, oldMap)
                    end
                end)
                return
            end
            local path, values: unknown = meta1, meta2
            local changed: boolean, oldMap = updateMapValues(node.MyMap, path, values)
            if changed then
                local oldData: any? = Path.get(oldMap, path)
                local newData: any? = Path.get(node.MyMap, path)
                node._setPlayerMapSignal:Fire(path, newData, oldData, oldMap)
            end
        elseif action == "DestroyPlayerMap" then
            node.MyMap = nil
            node._pendingMapOps = nil
            node._destroyPlayerMapSignal:Fire()
        end
    end)
end

if RunService:IsRunning() then
    _handleMaps()
end

function NodePoint.UpdateMapCustom(self: NodePoint, map: { any }, path: { any }, val: any)
    updateMap(map, path, val)
end

function NodePoint.NewPlayerMap(self: NodePoint, player: Player, mapData: { any })
    assert(IsServer, "You can only create a map on the server")

    self.PlayerMaps[player.UserId] = mapData
    MapNetworkEvent:PostPriority(player, self.Identifier, MAP_ENUMS.NewPlayerMap, mapData)
end

function NodePoint.SetPlayerMap(self: NodePoint, player: Player, path: { any }, value: any)
    local map: any = self.PlayerMaps[player.UserId]

    assert(map, "Invalid or nil existing map to player")

    updateMap(map, path, value)

    MapNetworkEvent:Post(player, self.Identifier, MAP_ENUMS.SetPlayerMap, path, value)
end
function NodePoint.TableInsertPlayerMap(self: NodePoint, player: Player, path: { any }, value: any)
    local map: any = self.PlayerMaps[player.UserId]

    assert(map, "Invalid or nil existing map to player")

    local path, val = path, value
    local newData: any? = Path.get(map, path)
    local index = #newData + 1
    newData[index] = val

    MapNetworkEvent:Post(player, self.Identifier, MAP_ENUMS.TableInsertPlayerMap, path, value)
end
function NodePoint.TableRemovePlayerMap(self: NodePoint, player: Player, path: { any }, value: any)
    local map: any = self.PlayerMaps[player.UserId]

    assert(map, "Invalid or nil existing map to player")

    local path, val = path, value
    local newData: any? = Path.get(map, path)
    table.remove(newData, val)

    MapNetworkEvent:Post(player, self.Identifier, MAP_ENUMS.TableRemovePlayerMap, path, value)
end
function NodePoint.SetPlayerMapValues(self: NodePoint, player: Player, path: { any }, values: { [string]: any })
    local map: any = self.PlayerMaps[player.UserId]

    assert(map, "Invalid or nil existing map to player")

    updateMapValues(map, path, values)

    MapNetworkEvent:Post(player, self.Identifier, MAP_ENUMS.SetPlayerMapValues, path, values)
end

function NodePoint.DestroyPlayerMap(self: NodePoint, player: Player)
    if self.PlayerMaps[player.UserId] == nil then
        return
    end
    self.PlayerMaps[player.UserId] = nil
    MapNetworkEvent:Post(player, self.Identifier, MAP_ENUMS.DestroyPlayerMap)
end

function NodePoint.ConnectPlayerMapDestroyed(self: NodePoint, callback: () -> nil): Signal.Connection
    return self._destroyPlayerMapSignal:Connect(callback)
end

function NodePoint.ConnectNewPlayerMap(self: NodePoint, callback: (map: { any }) -> nil): Signal.Connection
    assert((IsServer == false), "You can only listen tof a player map on the client")
    return self._newPlayerMapSignal:Connect(callback)
end

function NodePoint.ConnectPlayerMapUpdated(
    self: NodePoint,
    callback: (sPath: { any }, newValue: any, oldValue: any, oldMap: { any }) -> nil
): ...any
    return self._setPlayerMapSignal:Connect(callback)
end

function NodePoint.ConnectPlayerMap(
    self: NodePoint,
    path: { any },
    callback: (newValue: any, oldValue: any) -> nil,
    listenType: MapListenTypes?
): Signal.Connection
    listenType = listenType or "Value"

    assert((IsServer == false), "You can only listen to a player map on the client")

    return self._setPlayerMapSignal:Connect(function(sPath, newValue, oldValue, oldMap)
        if listenType == "Value" then
            local same: boolean = Table.DeepCompare(sPath, path)
            if not same then
                return
            end
            callback(newValue, oldValue)
        end

        if listenType == "NewValue" then
            local old: any? = Path.get(oldMap, path)
            if old ~= nil then
                return
            end
            callback(newValue, nil)
        end

        if listenType == "TopLevelChange" then
            if sPath[1] ~= path[1] then
                return
            end
            local k = sPath[1]
            callback(self.MyMap[k], oldMap[k])
        end

        if listenType == "EntireMap" then
            callback(self.MyMap, oldMap)
        end
    end)
end

function NodePoint.GetPlayerMap(self: NodePoint, player: Player?): ({ any } | { [string]: any })?
    if IsServer then
        assert(player, "PLAYER IS NIL, Player needed to be passed")
        return self.PlayerMaps[player.UserId]
    else
        return self.MyMap
    end
end

function NodePoint.GetIndexInPlayerMap(
    self: NodePoint,
    index: number | string,
    player: Player?
): ({ any } | { [string]: any })?
    if IsServer then
        assert(player, "PLAYER IS NIL, Player needed to be passed")

        local playerMap = self.PlayerMaps[player.UserId]
        return playerMap and playerMap[index]
    else
        return self.MyMap[index]
    end
end

function NodePoint.IgnoreClient(self: NodePoint)
    self._ignoreClient = true
end
function NodePoint.GetSignal(self: NodePoint): Signal.Signal<>
    return self.Signal
end

function NodePoint._setStorage(self: NodePoint, value: any)
    self.Storage = value
    self.Signal:Fire(value)
    self._valueChangedSignal:Fire(value)
end
function NodePoint.Set(self: NodePoint, value: any, player: Player?)
    if IsServer then
        if player then
            self.PlayerStorage[player.UserId] = value
            NetworkEvent:Post(player, self.Identifier, ActionTypes.Set, value)
        else
            self:_setStorage(value)
            NetworkEvent:PostAll(self.Identifier, ActionTypes.Set, value)
        end
    else
        self:_setStorage(value)
    end
end
function NodePoint.GetAwait(self: NodePoint): any
    if self.Storage == nil then
        self._valueChangedSignal:Wait()
        task.wait()
    end
    return self.Storage
end
function NodePoint.Get(self: NodePoint, player: Player?): any
    return if player then self.PlayerStorage[player.UserId] else self.Storage
end

function NodePoint.Request(
    self: NodePoint,
    ...
): Signal.Signal<> & { Timeout: (self: {}, t: number, callback: () -> nil?) -> nil }
    if IsServer then
        warn("Can make request signal on client")
        return
    end
    local requestSignal = Signal.new()
    local function destroySignal(int)
        if self._requestSignals[int] == nil then
            return
        end
        self._requestSignals[int]:Destroy()
        self._requestSignals[int] = nil
    end
    if self._requestInterval == nil then
        GetNode(self, self.Identifier .. "_ReturnNODE"):Connect(function(interval, ...)
            if self._requestSignals[interval] == nil then
                return
            end
            self._requestSignals[interval]:Fire(...)
            destroySignal(interval)
            requestSignal = nil
        end)
        self._requestInterval = 0
    end
    self._requestInterval += 1
    local int = self._requestInterval
    if self._requestSignals == nil then
        self._requestSignals = {}
    end
    self._requestSignals[self._requestInterval] = requestSignal
    GetNode(self, self.Identifier .. "_RequestNODE"):Fire(self._requestInterval, ...)

    function requestSignal:Timeout(t: number, callback: () -> nil?)
        task.delay(t, function()
            if requestSignal then
                if callback then
                    task.spawn(callback)
                end
                requestSignal:Fire()
                destroySignal(int)
            end
        end)
    end
    return requestSignal
end
function NodePoint.CancelAllRequest(self: NodePoint)
    if not IsServer then
        warn("Can only cancel request on the server")
        return
    end
    if self._requestSignals == nil then
        return
    end
    for i, signal in self._requestSignals do
        signal:Fire()
        signal:Destroy()
    end
    self._requestSignals = nil
end
function NodePoint.HandleRequest(self: NodePoint, callback: (...any) -> ...any): Signal.Connection
    if IsServer then
        return GetNode(self, self.Identifier .. "_RequestNODE"):Connect(function(player, interval, ...)
            local res = { callback(player, ...) }
            if res[1] == "_CANCELRETURN" then
                return
            end
            GetNode(self, self.Identifier .. "_ReturnNODE"):FireClient(player, interval, unpack(res))
        end)
    else
        warn("Can only handle request on the server")
    end
end
function NodePoint.PerformParallelAwait(self: NodePoint, functionName: string, ...)
    if self._actorTaskInterval == nil then
        self._actorTaskInterval = 0
    end
    self._actorTaskInterval += 1
    local taskNumb = self._actorTaskInterval
    self._actor:SendMessage("Perform", functionName, taskNumb, ...)
    self._parallelCoroutines[taskNumb] = coroutine.running()
    coroutine.yield()
    self._parallelCoroutines[taskNumb] = nil
    local res = self._awaitingTask[taskNumb]
    if type(res) == "table" then
        res = Table.Copy(res, true)
    end
    self._awaitingTask[taskNumb] = nil
    return res
end
function NodePoint.ConnectModuleParallel(self: NodePoint, moduleScript: ModuleScript)
    task.spawn(function()
        local actor = script.Actor:Clone()
        actor.Name = "_parallelModule"
        self._actor = actor

        local co = coroutine.running()
        local done = false

        actor.Finish.Event:Connect(function()
            done = true
            assert(coroutine.resume(co))
        end)

        if IsServer then
            local container = game.ServerScriptService:FindFirstChild("_parallelModulesContainer")
            if container == nil then
                container = Instance.new("Folder")
                container.Name = "_parallelModulesContainer"
                container.Parent = game.ServerScriptService
            end
            actor.Parent = container
            actor.Run:FindFirstChild("SActorTask").Enabled = true
        else
            local container = game.Players.LocalPlayer.PlayerScripts:FindFirstChild("_parallelModulesContainer")
            if container == nil then
                container = Instance.new("Folder")
                container.Name = "_parallelModulesContainer"
                container.Parent = game.Players.LocalPlayer.PlayerScripts
            end
            actor.Parent = container
            actor.Run:FindFirstChild("CActorTask").Enabled = true
        end
        if self._parallelCoroutines == nil then
            self._parallelCoroutines = {}
        end
        if self._awaitingTask == nil then
            self._awaitingTask = {}
        end

        actor:WaitForChild("Return").Event:Connect(function(taskNumb, res)
            self._awaitingTask[taskNumb] = res
            assert(coroutine.resume(self._parallelCoroutines[taskNumb]))
            self._parallelCoroutines[taskNumb] = nil
        end)
        if done == false then
            coroutine.yield()
        end

        actor:SendMessage("SetModule", moduleScript)
    end)
end

-- for the client to await for the server to replicate an asset
function NodePoint.AwaitAsset(self: NodePoint, assetName: string): Instance
    if IsServer then
        return error("You can't await for an asset on the server")
    end

    if type(self.Identifier) ~= "string" then
        return error("Node Identifier/Name must be a string to use asset beacons")
    end

    local nodeName = self.Identifier

    local loadedAssetsFolder = ReplicatedStorage:WaitForChild("_loadedAssets")

    local asset = loadedAssetsFolder:WaitForChild(nodeName .. "_" .. assetName, 30)

    if asset == nil then
        warn("Asset has not been provided by the server (Timeout - 30 Seconds) | " .. assetName)
        return
    end

    local function awaitExpected()
        local expectedCount = asset:GetAttribute("ExpectedInstances") or 0
        if #asset:GetDescendants() < expectedCount then
            local timeStarted = os.clock()
            repeat
                task.wait(0.5)
            until #asset:GetDescendants() >= expectedCount or math.abs(timeStarted - os.clock()) > 30

            if math.abs(timeStarted - os.clock()) > 30 then
                return error(
                    `Timeout awaiting expected instances for asset: {assetName} expectedCount: {expectedCount} got: {#asset:GetDescendants()}`
                )
            end
        end
    end
    awaitExpected()
    asset = asset:Clone()
    awaitExpected()

    return asset
end

-- this exist as a class and as long 1 class for the asset name exist it will be provided
-- to the replicated storage
function NodePoint.CreateAssetBeacon(self: NodePoint, asset: Instance, player: Player?)
    if type(self.Identifier) ~= "string" then
        return error("Node Identifier/Name must be a string to use asset beacons")
    end
    return AssetBeacon.new(self.Identifier, asset, player)
end

export type SchemaEffect = Schema.SchemaEffect
export type Schema<T = {}> = Schema.Schema<T>
function NodePoint.Schema<T>(self: NodePoint): Schema
    if self._existingSchema then
        return self._existingSchema
    end

    self._existingSchema = Schema.new(self.Identifier)

    return self._existingSchema
end

function NodePoint.Connect<Args..., Results...>(self: NodePoint, callback: (Args...) -> Results...): Signal.Connection
    table.insert(self._signalCallbacks, callback)
    return self.Signal:Connect(callback, function()
        local index = table.find(self._signalCallbacks, callback)
        if index then
            table.remove(self._signalCallbacks, index)
        end
    end)
end
function NodePoint.ConnectPlayerOnce(
    self: NodePoint,
    player: Player,
    callback: (...any) -> ...any,
    condition: () -> boolean?
): Signal.Connection
    local connection
    local playerRemoving

    connection = self:Connect(function(requestedPlayer: Player, ...: any)
        if requestedPlayer ~= player then
            return
        end
        if condition and condition(...) == false then
            return
        end
        connection:Disconnect()
        playerRemoving:Disconnect()

        callback(...)
    end)

    playerRemoving = Players.PlayerRemoving:Connect(function(playerLeft: Player)
        if player == playerLeft and connection.Connected then
            connection:Disconnect()
            playerRemoving:Disconnect()
        end
    end)

    return connection
end

export type SerialTypes =
    "boolean"
    | "uint4"
    | "uint8"
    | "uint16"
    | "uint24"
    | "uint32"
    | "int4"
    | "int8"
    | "int16"
    | "int24"
    | "int32"
    | "float8"
    | "float16"
    | "float32"
    | "double"
    | "double128"
    | "string"
    | "enum"
    | "vector3"
    | "cframe"
function NodePoint.SerializeNetwork(self: NodePoint, serialMap: { [any]: SerialTypes })
    self._serialMap = serialMap
end
function NodePoint.SerializeNetworkEnums(self: NodePoint, enumMap: { [number]: string })
    self._serialEnumMap = enumMap
end
setmetatable(Nodes, { __index = GetNode })

if IsServer then
    local ExploitReporter =
        require(game:GetService("ServerScriptService").SharedSystems.RemoteGuardSystem.ExploitReporter)
    local RateLimit = require("@packages/ReplicaShared").RateLimit

    const RATE_LIMIT_WHITELIST = {
        REQUEST_ASSET = true,
        REQUEST_UNIT_VFX = true
    }

    local nodeRateLimits: { [any]: any } = {}

    local function isRateLimitWhitelisted(id: any): boolean
        if typeof(id) ~= "string" then
            return false
        end
        local baseName = id:gsub("_RequestNODE$", "")

        return RATE_LIMIT_WHITELIST[baseName]
    end

    local function getNodeRateLimit(id: any)
        local rateLimit = nodeRateLimits[id]

        if not rateLimit then
            rateLimit = RateLimit.New(30)
            nodeRateLimits[id] = rateLimit
        end

        return rateLimit
    end

    OnPlayerAdded(function(player: Player)
        for id, node in _nodeContainer do
            if node.Storage ~= nil then
                NetworkEvent:PostPriority(player, id, ActionTypes.Set, node.Storage)
            end
        end
    end)
    OnPlayerRemoving(function(player: Player)
        for id, node in _nodeContainer do
            node.PlayerStorage[player.UserId] = nil
            node.PlayerMaps[player.UserId] = nil
        end
    end)
    NetworkEvent:Listen(function(player: Player, id: any, ...)
        if type(id) == "table" then
            warn("Table is an invalid node identifier")
            return
        end
        if Nodes[id]._ignoreClient then
            warn(`Node {id} ignored by server because of NodePoint:IgnoreClient() was called`)
            return
        end

        if isRateLimitWhitelisted(id) and getNodeRateLimit(id):CheckRate(player) == false then
            return
        end

        local args = if Nodes[id]._serialMap
            then _ReadSerializedPacket(Nodes[id]._serialMap, Nodes[id]._serialEnumMap or false, ...)
            else { ... }

        local isSafe, violationReason = ArgumentGuard.Check(args, id)
        if not isSafe then
            warn(`RemoteGuard blocked {player.Name} on {id}: {violationReason}`)
            ExploitReporter.Report(player, id, violationReason, args)
            return
        end

        Nodes[id].Signal:Fire(player, unpack(args))
    end)
elseif NetworkEvent then
    NetworkEvent:Listen(function(id: any, at: number, ...)
        local node = Nodes[id]
        if ActionTypes.Set == at then
            node._valueChangedSignal:Fire(...)
            node.Storage = ...
        end
        if node._serialMap then
            node.Signal:Fire(unpack(_ReadSerializedPacket(Nodes[id]._serialMap, node._serialEnumMap or false, ...)))
        else
            node.Signal:Fire(...)
        end
    end)
end
return Nodes
