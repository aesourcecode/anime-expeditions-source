-- do NOT use this, this is AI generated BUT idea with having 1 server that is source of
-- truth and having queue is good

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = require(game.ServerStorage.Modules.CloudServices).MessagingService
local DatastoreService = require(game.ServerStorage.Modules.CloudServices).DataStoreService

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local DATASTORE_NAME = "SerialNumbersStore"
local MESSAGE_TOPIC = "SerialNumber"
local SAVE_CACHE = {}
local QUEUE = {}

-- // Server States
local LOCKED = false
local SERVER_ID = game:GetService("HttpService"):GenerateGUID(false)

-- // Datastore
local SerialNumbersStore = DatastoreService:GetDataStore(DATASTORE_NAME)

local function safePublish(topic: string, msg: any)
    local success, result = pcall(function()
        return MessagingService:PublishAsync(topic, msg)
    end)
    if not success then
        warn(result)
    end
    return success
end

local function loadFromDatastore(itemName: string)
    if SAVE_CACHE[itemName] then
        return SAVE_CACHE[itemName]
    end
    local value
    local retries = 0
    while retries < 5 do
        local success, result = pcall(function()
            return SerialNumbersStore:GetAsync(itemName)
        end)
        if success then
            value = result or 0
            break
        else
            retries += 1
            task.wait(2)
        end
    end

    SAVE_CACHE[itemName] = value or 0
    return SAVE_CACHE[itemName]
end

local function requestLock(callback)
    if LOCKED then
        return false
    end
    LOCKED = true
    callback()
end

local function releaseLock()
    LOCKED = false
    processQueue()
end

function processQueue()
    if LOCKED then
        return
    end
    if #QUEUE == 0 then
        return
    end
    local request = table.remove(QUEUE, 1)

    requestLock(function()
        local itemName, callback = request.itemName, request.callback
        if not SAVE_CACHE[itemName] then
            loadFromDatastore(itemName)
        end
        local newSerial = SAVE_CACHE[itemName] + 1
        SAVE_CACHE[itemName] = newSerial
        safePublish(MESSAGE_TOPIC .. "_Update", { server = SERVER_ID, data = { [itemName] = newSerial } })
        if callback then
            callback(newSerial)
        end
        task.defer(releaseLock)
    end)
end

function generateNewSerial(itemName: string, callback)
    table.insert(QUEUE, { itemName = itemName, callback = callback })
    processQueue()
end

MessagingService:SubscribeAsync(MESSAGE_TOPIC .. "_Update", function(message)
    local msg = message.Data
    if msg.server == SERVER_ID then
        return
    end

    local newData = msg.data
    for key, value in newData do
        if (SAVE_CACHE[key] or 0) < value then
            SAVE_CACHE[key] = value
        end
    end
end)

MessagingService:SubscribeAsync(MESSAGE_TOPIC .. "_Get", function()
    safePublish(MESSAGE_TOPIC .. "_Update", { server = SERVER_ID, data = SAVE_CACHE })
end)
safePublish(MESSAGE_TOPIC .. "_Get")

Nodes.SERIAL_GET:Connect(function(player, itemName)
    generateNewSerial(itemName, function(serial)
        print("New serial for", itemName, "is", serial)
    end)
end)

game:BindToClose(function()
    for itemName, value in SAVE_CACHE do
        pcall(function()
            SerialNumbersStore:SetAsync(itemName, value)
        end)
    end
end)
