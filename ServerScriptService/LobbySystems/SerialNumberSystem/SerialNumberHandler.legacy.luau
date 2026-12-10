-- This is NOT ai generated, but this is not consistent and just bad. also it possible to
-- generate the SAME serial number or don't generate it at all

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = require(game.ServerStorage.Modules.CloudServices).MessagingService
local DatastoreService = require(game.ServerStorage.Modules.CloudServices).DataStoreService

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

-- // Constants
local DATASTORE_NAME = "SerialNumbersStore"
local MESSAGE_TOPIC = "SerialNumber"
local RETRY_DELAY = 2
local MAX_RETRIES = 5
local SAVE_CACHE = {}

-- // Datastore
local SerialNumbersStore = DatastoreService:GetDataStore(DATASTORE_NAME)

-- // Main
local function save(itemName: string, value: number): boolean
    local retries = 0

    while retries < MAX_RETRIES do
        local success, result = pcall(function()
            return SerialNumbersStore:UpdateAsync(itemName, function()
                return value
            end)
        end)

        if success then
            return true
        end

        retries += 1
        task.wait(RETRY_DELAY)
    end

    return false
end

local function safePublish(topic: string, msg: any): boolean
    local success, result = pcall(function()
        return MessagingService:PublishAsync(topic, msg)
    end)

    if not success then
        warn(result)
    end

    return success
end

local function generateNewSerial(itemName: string): number?
    local prevSerial = SAVE_CACHE[itemName]

    -- Try to get value from cached data
    if prevSerial then
        local newSerial = SAVE_CACHE[itemName] + 1
        SAVE_CACHE[itemName] = newSerial

        safePublish(MESSAGE_TOPIC .. "_Update", { [itemName] = newSerial })
        return newSerial
    end

    -- Try to pull value from datastore
    if not prevSerial then
        local retries = 0
        local newSerial = nil

        while retries < MAX_RETRIES do
            local success, result = pcall(function()
                return SerialNumbersStore:UpdateAsync(itemName, function(oldValue)
                    newSerial = (oldValue or 0) + 1
                    return newSerial
                end)
            end)

            if not success then
                warn(result)
            end

            -- if get new value, update other servers with this value
            if success then
                SAVE_CACHE[itemName] = newSerial
                safePublish(MESSAGE_TOPIC .. "_Update", { [itemName] = newSerial })
                return newSerial
            end

            retries += 1
            task.wait(RETRY_DELAY)
        end
    end
end

-- // Subscribe to updates
MessagingService:SubscribeAsync(MESSAGE_TOPIC .. "_Get", function()
    safePublish(MESSAGE_TOPIC .. "_Update", SAVE_CACHE)
end)

MessagingService:SubscribeAsync(MESSAGE_TOPIC .. "_Update", function(message)
    local newData = message.Data
    for key, value in newData do
        if (SAVE_CACHE[key] or 0) < value then
            SAVE_CACHE[key] = value
        end
    end
end)

-- // Pull data from other servers on initialization
safePublish(MESSAGE_TOPIC .. "_Get")

-- // Save on server close
game:BindToClose(function()
    for itemName, count in SAVE_CACHE do
        save(itemName, count)
    end
    SAVE_CACHE = {}
end)

-- // Node Connections Nodes.SERIAL_GET:IgnoreClient()
Nodes.SERIAL_GET:Connect(function(player, itemName)
    local new = generateNewSerial(itemName)
    print(new)
end)
