--[[

CloudServices

Returns DataStoreService, MemoryStoreService, and MessagingService. All three throw in
local files (see Utils:IsLocalFile), so those get in-memory stand-ins that behave like a
single server. Only the methods the game uses are implemented, and nothing persists
between sessions.

--]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)

local isLocalFile = Utils:IsLocalFile()

local CloudServices = {}

-- Mimics the serialization round trip the real services apply to stored values.
local function serialize(value: any): any
    if value == nil then
        return nil
    end
    return HttpService:JSONDecode(HttpService:JSONEncode({ value }))[1]
end

local function createMap()
    local entries = {}
    local map = {}

    local function read(key: string)
        local entry = entries[key]
        if entry and entry.ExpiresAt <= os.clock() then
            entries[key] = nil
            return nil
        end
        return entry
    end

    function map:GetAsync(key: string)
        local entry = read(key)
        if entry then
            return serialize(entry.Value), entry.SortKey
        end
        return nil
    end

    function map:SetAsync(key: string, value: any, expiration: number, sortKey: any?)
        entries[key] = {
            ExpiresAt = os.clock() + expiration,
            SortKey = sortKey,
            Value = serialize(value)
        }
        return true
    end

    function map:UpdateAsync(key: string, transform: (any, any) -> (any, any), expiration: number)
        local entry = read(key)
        local value, sortKey = transform(serialize(entry and entry.Value), entry and entry.SortKey)
        if value == nil then
            return nil
        end
        map:SetAsync(key, value, expiration, sortKey)
        return serialize(value), sortKey
    end

    function map:RemoveAsync(key: string)
        entries[key] = nil
    end

    return map
end

local function createMemoryStoreService()
    local maps = {}
    local service = {}

    local function getMap(kind: string, name: string)
        local id = `{kind}/{name}`
        maps[id] = maps[id] or createMap()
        return maps[id]
    end

    function service:GetHashMap(name: string)
        return getMap("HashMap", name)
    end

    function service:GetSortedMap(name: string)
        return getMap("SortedMap", name)
    end

    return service
end

local function createSortedPages(entries: { [string]: any }, ascending: boolean, pageSize: number)
    local items = {}
    for key, value in entries do
        table.insert(items, { key = key, value = value })
    end
    table.sort(items, function(a, b)
        if ascending then
            return a.value < b.value
        end
        return a.value > b.value
    end)

    local pageIndex = 1
    local pages = {}

    function pages:GetCurrentPage()
        local page = {}
        local first = (pageIndex - 1) * pageSize + 1
        for index = first, math.min(first + pageSize - 1, #items) do
            table.insert(page, table.clone(items[index]))
        end
        return page
    end

    function pages:AdvanceToNextPageAsync()
        pageIndex += 1
        pages.IsFinished = pageIndex * pageSize >= #items
    end

    pages.IsFinished = pageSize >= #items
    return pages
end

local function createDataStore()
    local entries: { [string]: any } = {}
    local store = {}

    function store:GetAsync(key: string)
        return serialize(entries[key])
    end

    function store:SetAsync(key: string, value: any)
        entries[key] = serialize(value)
    end

    function store:UpdateAsync(key: string, transform: (any, any) -> any)
        local value = transform(serialize(entries[key]), nil)
        if value == nil then
            return nil
        end
        entries[key] = serialize(value)
        return serialize(value)
    end

    function store:RemoveAsync(key: string)
        local value = entries[key]
        entries[key] = nil
        return value
    end

    function store:GetSortedAsync(ascending: boolean, pageSize: number)
        return createSortedPages(entries, ascending, pageSize)
    end

    return store
end

local function createDataStoreService()
    local stores = {}
    local service = {}

    local function getStore(kind: string, name: string, scope: string?)
        local id = `{kind}/{name}/{scope or "global"}`
        stores[id] = stores[id] or createDataStore()
        return stores[id]
    end

    function service:GetDataStore(name: string, scope: string?)
        return getStore("DataStore", name, scope)
    end

    function service:GetOrderedDataStore(name: string, scope: string?)
        return getStore("OrderedDataStore", name, scope)
    end

    function service:GetRequestBudgetForRequestType()
        return math.huge
    end

    return service
end

local function createMessagingService()
    local topics: { [string]: BindableEvent } = {}
    local service = {}

    local function getTopic(topic: string)
        topics[topic] = topics[topic] or Instance.new("BindableEvent")
        return topics[topic]
    end

    function service:PublishAsync(topic: string, data: any)
        getTopic(topic):Fire({ Data = serialize(data), Sent = DateTime.now().UnixTimestamp })
    end

    function service:SubscribeAsync(topic: string, callback: (message: any) -> ()): RBXScriptConnection
        return getTopic(topic).Event:Connect(callback)
    end

    return service
end

CloudServices.DataStoreService = if isLocalFile
    then createDataStoreService() :: any
    else game:GetService("DataStoreService")
CloudServices.MemoryStoreService = if isLocalFile
    then createMemoryStoreService() :: any
    else game:GetService("MemoryStoreService")
CloudServices.MessagingService = if isLocalFile
    then createMessagingService() :: any
    else game:GetService("MessagingService")

return CloudServices
