local MessagingService = require(game.ServerStorage.Modules.CloudServices).MessagingService
local MemoryStoreService = require(game.ServerStorage.Modules.CloudServices).MemoryStoreService
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Maid = require("@packages/Maid")
local Utils = require(Shared.Utils)

local LockMap = MemoryStoreService:GetSortedMap("CommunicatorSessionLock")
local LOCK_TTL, MEMSTORE_TTL = 10, 60
local Server = {}
Server.ServerLifeTime = 60 * 60
Server.MemoryStore = MemoryStoreService:GetHashMap("_ServerData")
Server.ServerId = game.JobId
Server.TakenActions = {}

local Communicator = {}
Communicator.__index = Communicator

export type Class = typeof(setmetatable(
    {} :: {
        Maid: Maid.Class,
        Topics: {
            [string]: {
                Connection: RBXScriptConnection,
                Callbacks: {}
            }
        }
    },
    Communicator
))

export type CrossServerMessage = {
    Data: any,
    Sent: number -- tick()
}

function Communicator.new(): Class
    local self = setmetatable({
        Maid = Maid.new(),
        Topics = {}
    }, Communicator)

    return self
end

function Communicator._print(self: Class, ...)
    return print("[Communicator]: ", ..., debug.traceback(nil, 2))
end

function Communicator._warn(self: Class, ...)
    return warn("[Communicator]: ", ..., debug.traceback(nil, 2))
end

function Communicator._executeCallbacks(self: Class, topic: string, ...)
    if not self.Topics[topic].Callbacks then
        return
    end

    for _, callback in self.Topics[topic].Callbacks do
        task.spawn(callback, ...)
    end
end

function Communicator._subscribe(self: Class, topic: string)
    if self.Topics[topic] and self.Topics[topic].Connection then
        self:_warn(`already subscribed to {topic}`)
        return
    end

    if not self.Topics[topic] then
        self.Topics[topic] = {
            Connection = nil,
            Callbacks = {}
        }
    end

    self.Topics[topic].Connection = MessagingService:SubscribeAsync(topic, function(message)
        self:_executeCallbacks(topic, message.Data)
    end)

    self.Maid:Add(self.Topics[topic].Connection)
end

function Communicator._unsubscribe(self: Class, topic: string)
    if not self.Topics[topic].Connection then
        return
    end

    self.Topics[topic].Connection:Disconnect()
    self.Topics[topic].Connection = nil
end

function Communicator._getSessionLock(self: Class, key: string, timeout: number?): string?
    local token = Server.ServerId
    local deadline = os.clock() + (timeout or 5)

    while os.clock() < deadline do
        local ok, newVal = pcall(function()
            return LockMap:UpdateAsync(key, function(old)
                local now = os.time()
                if old and old.token and old.expires and old.expires > now then
                    return old
                end
                return { expires = now + LOCK_TTL, token = token }
            end, MEMSTORE_TTL)
        end)

        if ok and newVal and newVal.token == token then
            return token
        end

        -- Slow spin: every iteration is a MemoryStore UpdateAsync, keep them rare
        task.wait(0.35 + math.random() * 0.3)
    end

    return nil
end

function Communicator._releaseSessionLock(self: Class, key: string, token: string?)
    pcall(function()
        LockMap:UpdateAsync(key, function(old)
            if old and old.token == token then
                return nil
            end

            return old
        end, MEMSTORE_TTL)
    end)
end

function Communicator.BindCallback(self: Class, topic: string, callback: () -> nil): () -> ()
    if not self.Topics[topic] or not self.Topics[topic].Connection then
        self:_subscribe(topic)
    end

    table.insert(self.Topics[topic].Callbacks, callback)

    local function cleanUp()
        local index = table.find(self.Topics[topic].Callbacks, callback)
        if index then
            table.remove(self.Topics[topic].Callbacks, index)
        end

        if #self.Topics[topic].Callbacks <= 0 then
            self:_unsubscribe(topic)
        end
    end

    return cleanUp
end

function Communicator.PostTopicAsync(self: Class, topic: string, message: any)
    local function post()
        return MessagingService:PublishAsync(topic, {
            Data = message,
            ServerId = Server.ServerId
        })
    end

    Utils:RetryUntilSuccessAsync(post, {
        MaxRepeats = 10,
        RepeatDelay = 1
    })
end

function Communicator.ExecuteOncePerServer(self: Class, key: string, calback: () -> nil, ...): (boolean, string?)
    local token = self:_getSessionLock(key, 5)
    if not token then
        return false, "busy"
    end

    local ok, err = pcall(calback, ...)
    self:_releaseSessionLock(key, token)
    if not ok then
        return false, err
    end
    return true
end

-- Same as ExecuteOncePerServer but fails fast: losers give up after `timeout` seconds
-- instead of spinning the MemoryStore lock for the full 5s.
function Communicator.TryExecuteOncePerServer(
    self: Class,
    key: string,
    timeout: number?,
    calback: () -> nil,
    ...
): (boolean, string?)
    local token = self:_getSessionLock(key, timeout or 0.5)
    if not token then
        return false, "busy"
    end

    local ok, err = pcall(calback, ...)
    self:_releaseSessionLock(key, token)
    if not ok then
        return false, err
    end
    return true
end

function Communicator.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Communicator
