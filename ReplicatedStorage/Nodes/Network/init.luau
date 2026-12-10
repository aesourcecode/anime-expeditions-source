-- Network module created by forbrad
local RunService = game:GetService("RunService")
local Queue = require(script:WaitForChild("Queue"))

local PostSequenceQueue = Queue.New()

type Listener = {
    Disconnect: (self: Listener) -> nil
}

export type ServerEvent = {
    EventName: string,
    Remote: RemoteEvent,
    Post: (self: ServerEvent, client: Player, ...any) -> nil,
    PostSequence: (self: ServerEvent, client: Player, ...any) -> nil,
    PostAllSequence: (self: ServerEvent, ...any) -> nil,
    PostPriority: (self: ServerEvent, client: Player, ...any) -> nil,
    PostAll: (self: ServerEvent, ...any) -> nil,
    Listen: (self: ServerEvent, callback: (Player, ...any) -> ...any) -> Listener,
    AddMiddleware: (self: ServerEvent, callback: (Player, ...any) -> boolean) -> number,
    RemoveMiddleware: (self: ServerEvent, id: number) -> nil,
    RejectGetRequest: boolean,
    UnreliableListen: (self: ServerEvent, callback: (Player, ...any) -> nil) -> Listener,
    UnreliablePost: (self: ServerEvent, client: Player, ...any) -> nil,
    UnreliablePostAll: (self: ServerEvent, ...any) -> nil,
    PostHere: (self: ServerEvent, Client: Player, ...any) -> nil,
    PlayerAddedPayload: (self: ServerEvent, callback: (client: Player) -> any) -> RBXScriptConnection
}

type GetRequest = {
    Do: (self: GetRequest, callback: (...any) -> nil) -> nil,
    Await: (self: GetRequest) -> nil
}
export type ClientEvent = {
    EventName: string,
    Remote: RemoteEvent,
    Post: (self: ClientEvent, ...any) -> nil,
    Listen: (self: ClientEvent, callback: (...any) -> nil) -> Listener,
    Get: (self: ClientEvent, ...any) -> GetRequest,
    GetRemote: (self: ClientEvent) -> RemoteEvent,
    UnreliableListen: (self: ClientEvent, callback: (...any) -> nil) -> Listener,
    UnreliablePost: (self: ClientEvent, ...any) -> nil,
    PostHere: (self: ServerEvent, ...any) -> nil
}

type Network = {
    Server: { [string]: ServerEvent },
    Client: { [string]: ClientEvent },
    AddMiddleware: (self: Network, callback: (Player, ...any) -> boolean) -> number,
    RemoveMiddleware: (self: Network, id: number) -> nil,
    Init: (self: Network) -> nil
}
local Network: Network = {}
local NetworkEvents = script:WaitForChild("NetworkEvents")
local EventContainer = {}
local GetRequest = {}
local ClientInitted: boolean = false
local ServerInitted: boolean = false

local function ServerInit()
    local OnNewSequence = Network.Server.OnNewSequence
    Network.Server.ClientNetworkReady:Listen(function(player)
        player:SetAttribute("NetworkReady", true)
    end)
    RunService.Heartbeat:Connect(function()
        PostSequenceQueue:Flush(function(list)
            local eventData = {}
            for _, data in list do
                if eventData[data.Client] == nil then
                    eventData[data.Client] = {}
                end
                if eventData[data.Client][data.EventName] == nil then
                    eventData[data.Client][data.EventName] = {}
                end
                table.insert(eventData[data.Client][data.EventName], data.Args)
            end
            for client, data in eventData do
                OnNewSequence:PostPriority(client, data)
            end
        end)
    end)
end

local function ClientInit()
    local OnNewSequence = Network.Client.OnNewSequence
    OnNewSequence:Listen(function(dataList)
        for eventName, eventData in dataList do
            for _, args in eventData do
                Network.Client[eventName]:PostHere(unpack(args))
            end
        end
    end)
    RunService.Heartbeat:Wait()
    Network.Client.ClientNetworkReady:Post()
end

GetRequest.__index = GetRequest
function GetRequest.new(rID, Remote)
    local self = setmetatable({}, GetRequest)
    self.rID = rID
    self.Remote = Remote
    return self
end
function GetRequest:Do(callback)
    coroutine.wrap(function()
        local connection: RBXScriptConnection
        self.ReturnSignal = self.Remote:WaitForChild(self.Remote.Name .. "Return")
        connection = self.ReturnSignal.OnClientEvent:Connect(function(requestID, ...)
            if requestID == self.rID then
                connection:Disconnect()
                callback(...)
            end
        end)
    end)()
end
function GetRequest:Await()
    while self ~= nil do
        self.ReturnSignal = self.Remote:WaitForChild(self.Remote.Name .. "Return")
        local results = { self.ReturnSignal.OnClientEvent:Wait() }
        if results[1] == self.rID then
            return unpack(results, 2)
        end
    end
end
local Listener = {}
Listener.__index = Listener
function Listener.new(signal: RBXScriptSignal, callback, onDisconnected)
    local self = setmetatable({}, Listener)
    self.Callback = callback
    self.Connection = signal:Connect(callback)
    self.OnDisconnected = onDisconnected
    return self
end
function Listener:Disconnect()
    self.Connection:Disconnect()
    self.OnDisconnected()
end
local ServerPost = {}
ServerPost.__index = ServerPost
function ServerPost.new(client: Player, postRemote: RemoteEvent, ...)
    local self = setmetatable({}, ServerPost)
    self._PostData = { ... }
    self.Client = client
    self.PostRemote = postRemote
    return self
end

--[[
    Add middleware to the entire network
]]
local UniversalMiddlewareCount = 0
local UniversalMiddleware = {}
function Network:AddMiddleware(callback)
    UniversalMiddlewareCount += 1
    local mwID = UniversalMiddlewareCount
    UniversalMiddleware[mwID] = callback
end

--[[
    Remove middleware from the entire network
]]
function Network:RemoveMiddleware(mwID)
    UniversalMiddleware[mwID] = nil
end
-- SERVER
Network.Server = {}
local ServerEvent = {}
ServerEvent.__index = ServerEvent
function ServerEvent.new(eventName: string): ServerEvent --Server event constructor
    if ServerInitted == false then
        ServerInitted = true
        task.spawn(ServerInit)
    end
    local self = setmetatable({}, ServerEvent)
    self.EventName = eventName
    EventContainer[self.EventName] = self

    self.ListenerCount = 0
    self.CurrentListners = {}

    self.Remote = Instance.new("RemoteEvent")
    self.Remote.Name = eventName
    self.Remote.Parent = NetworkEvents

    self.RejectGetRequest = false
    self.RejectWarned = false

    self.MiddlewareCount = 0
    self.CurrentMiddleware = nil
    return self
end
function ServerEvent:Post(client: Player, ...)
    self.Remote:FireClient(client, ...)
end
function ServerEvent:PostSequence(client: Player, ...)
    PostSequenceQueue:Add({ Client = client, Args = { ... }, EventName = self.EventName })
end
function ServerEvent:PostAllSequence(...)
    for _, client in game.Players:GetPlayers() do
        PostSequenceQueue:Add({ Client = client, Args = { ... }, EventName = self.EventName })
    end
end
function ServerEvent:PostPriority(client: Player, ...)
    if client:GetAttribute("NetworkReady") then
        self.Remote:FireClient(client, ...)
        return
    end
    local data = { ... }
    local connection
    connection = client:GetAttributeChangedSignal("NetworkReady"):Connect(function()
        if client:GetAttribute("NetworkReady") == false then
            return
        end
        connection:Disconnect()
        self.Remote:FireClient(client, unpack(data))
    end)
end
function ServerEvent:PostAll(...)
    self.Remote:FireAllClients(...)
end
function ServerEvent:AddMiddleware(callback)
    self.CurrentMiddleware = self.CurrentMiddleware or {}
    self.MiddlewareCount += 1
    local mwID = self.MiddlewareCount
    self.CurrentMiddleware[mwID] = callback
    return mwID
end
function ServerEvent:RemoveMiddleware(mwID)
    table.remove(self.CurrentMiddleware, mwID)
end
function ServerEvent:Listen(callback)
    self.ListenerCount += 1
    local lID = self.ListenerCount
    local newListener = Listener.new(self.Remote.OnServerEvent, function(client, header, ...)
        if header.Type == "Get" and self.RejectGetRequest then
            if self.RejectWarned == false then
                self.RejectWarned = true
                warn("Get request rejected for ", self.EventName, " event", "RejectGetRequest is set to true")
            end
            return
        elseif header.Type == "Get" then
            if self.ReturnRemote == nil then
                self.ReturnRemote = Instance.new("RemoteEvent")
                self.ReturnRemote.Name = self.EventName .. "Return"
                self.ReturnRemote.Parent = self.Remote
            end
        end
        if self.CurrentMiddleware ~= nil then
            local function checkMWGet()
                if header.Type == "Get" then
                    local requestID = header.RequestID
                    self.ReturnRemote:FireClient(client, requestID)
                end
            end
            for _, middlewareCallback in next, UniversalMiddleware do
                local mwResult = middlewareCallback(client, ...)
                if mwResult == false then
                    checkMWGet()
                    return
                end
            end
            for _, middlewareCallback in next, self.CurrentMiddleware do
                local mwResult = middlewareCallback(client, ...)
                if mwResult == false then
                    checkMWGet()
                    return
                end
            end
        end
        if header.Type == "Get" then
            local requestID = header.RequestID
            local results = { callback(client, ...) }
            self.ReturnRemote:FireClient(client, requestID, unpack(results))
        end
        if header.Type == "Post" then
            callback(client, ...)
        end
    end, function()
        self.CurrentListners[lID] = nil
    end)
    self.CurrentListners[lID] = newListener
    return newListener
end
function ServerEvent:PostHere(Client, ...)
    for _, listener in next, self.CurrentListners do
        task.spawn(listener.Callback, Client, { Type = "Post" }, ...)
    end
end
function ServerEvent:PlayerAddedPayload(callback)
    return game.Players.PlayerAdded:Connect(function(player)
        self:PostPriority(player, callback(player))
    end)
end
function ServerEvent:UnreliableListen(callback)
    if self.UnreliableRemote == nil then
        self.UnreliableRemote = Instance.new("UnreliableRemoteEvent")
        self.UnreliableRemote.Name = self.EventName .. "Unreliable"
        self.UnreliableRemote.Parent = self.Remote
    end
    self.ListenerCount += 1
    local lID = self.ListenerCount
    local newListener = Listener.new(self.UnreliableRemote.OnServerEvent, callback, function()
        self.CurrentListners[lID] = nil
    end)
    self.CurrentListners[lID] = newListener
    return newListener
end
function ServerEvent:UnreliablePost(Client, ...)
    if self.UnreliableRemote == nil then
        self.UnreliableRemote = Instance.new("UnreliableRemoteEvent")
        self.UnreliableRemote.Name = self.EventName .. "Unreliable"
        self.UnreliableRemote.Parent = self.Remote
    end
    self.UnreliableRemote:FireClient(Client, ...)
end
function ServerEvent:UnreliablePostAll(...)
    if self.UnreliableRemote == nil then
        self.UnreliableRemote = Instance.new("UnreliableRemoteEvent")
        self.UnreliableRemote.Name = self.EventName .. "Unreliable"
        self.UnreliableRemote.Parent = self.Remote
    end
    self.UnreliableRemote:FireAllClients(...)
end
local function ServerGetEvent(_, eventName: string): RemoteEvent
    return EventContainer[eventName] or ServerEvent.new(eventName)
end
setmetatable(Network.Server, { __index = ServerGetEvent })
-- CLIENT

Network.Client = {}
local ClientEvent = {}
ClientEvent.__index = ClientEvent

function ClientEvent.new(eventName: string): ClientEvent --Client event constructor
    if not RunService:IsRunning() then
        return nil :: ClientEvent
    end
    if ClientInitted == false then
        ClientInitted = true
        task.spawn(ClientInit)
    end
    local self = setmetatable({}, ClientEvent)
    self.EventName = eventName
    self.ListenerCount = 1
    self.CurrentListners = {}
    EventContainer[self.EventName] = self
    self.Remote = NetworkEvents:FindFirstChild(eventName)
    self.AwaitingRemote = false
    self.CurrentRequestID = 0
    if self.Remote == nil then
        coroutine.wrap(function()
            self.AwaitingRemote = true
            self.Remote = NetworkEvents:WaitForChild(eventName)
            self.AwaitingRemote = false
        end)()
    end
    return self
end
function ClientEvent:GetRemote()
    if self.AwaitingRemote then
        return NetworkEvents:WaitForChild(self.EventName)
    else
        return self.Remote
    end
end
function ClientEvent:Post(...)
    coroutine.wrap(function(...)
        local Remote: RemoteEvent = self:GetRemote()
        Remote:FireServer({ Type = "Post" }, ...)
    end)(...)
end
function ClientEvent:Listen(callback)
    self.ListenerCount += 1
    local lID = self.ListenerCount
    local newListener = Listener.new(self:GetRemote().OnClientEvent, callback, function()
        self.CurrentListners[lID] = nil
    end)
    self.CurrentListners[lID] = newListener
    return newListener
end
function ClientEvent:UnreliableListen(callback)
    self.ListenerCount += 1
    local lID = self.ListenerCount
    local newListener = Listener.new(
        self:GetRemote():WaitForChild(self.EventName .. "Unreliable").OnClientEvent,
        callback,
        function()
            self.CurrentListners[lID] = nil
        end
    )
    self.CurrentListners[lID] = newListener
    return newListener
end
function ClientEvent:UnreliablePost(...)
    coroutine.wrap(function(...)
        if self.UnreliableRemote == nil then
            self.UnreliableRemote = self:GetRemote():WaitForChild(self.EventName .. "Unreliable")
        end
        self.UnreliableRemote:FireServer(...)
    end)(...)
end
function ClientEvent:PostHere(...)
    for _, listener in next, self.CurrentListners do
        task.spawn(listener.Callback, ...)
    end
end
function ClientEvent:Get(...)
    self.CurrentRequestID += 1
    local newRequestID = self.CurrentRequestID
    local Remote: RemoteEvent = self:GetRemote()
    local req = GetRequest.new(newRequestID, Remote)
    Remote:FireServer({ Type = "Get", RequestID = newRequestID }, ...)
    return req
end
local function ClientGetEvent(_, eventName: string): RemoteEvent
    return EventContainer[eventName] or ClientEvent.new(eventName)
end
setmetatable(Network.Client, { __index = ClientGetEvent })
return Network
