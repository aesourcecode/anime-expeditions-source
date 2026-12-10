local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MemoryStoreService = require(ServerStorage.Modules.CloudServices).MemoryStoreService
local DataStoreService = require(ServerStorage.Modules.CloudServices).DataStoreService
local Players = game:GetService("Players")

local CrossServerCommunicator = require(ServerStorage.Modules.CrossServerCommunicator)
local ExternalStoreService = require(ServerStorage.Modules.ExternalStoreService)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtil = require(ReplicatedStorage.Shared.Utils.Table)
local Utils = require(ReplicatedStorage.Shared.Utils)

local LB_KEY = "Lb" -- This will reset all leaderboards.
local MAX_LB_SIZE = 100
local PAGE_SIZE = 100
-- Rank scans are the single most expensive request in the system (GetSortedAsync budget
-- is tiny); past the top pages we report "unranked" instead of walking on
local MAX_PAGES = 5
local KEY_RESULT_CACHE = 60 * 3
-- Snapshots refresh every CACHE_REFRESH; keeping them for 31 days was pure MemoryStore
-- bloat. A few refresh windows is all a cache needs - if it expires, the next reader
-- simply refetches once.
local CACHE_REFRESH = 60 * 6
local MEMORY_EXPIRATION = CACHE_REFRESH * 5
local EXTERNAL_EXPIRATION = 60 * 60 * 6

local DEFAULTS = {
    SetType = "Max" -- "Max" | "Min" - Only write if higher or lower number than previous score
}

local Leaderboard = {}
Leaderboard.__index = Leaderboard

export type SetType = "Max" | "Min"
export type Config = {
    Stat: string,
    SetType: SetType?,
    DatastoreName: string?,
    External: boolean?,
    ExternalTopN: number?
}

export type Class = typeof(setmetatable(
    {} :: {
        Name: string,
        Stat: string,
        Datastore: OrderedDataStore,
        MemoryStore: MemoryStoreHashMap,
        Communicator: CrossServerCommunicator.Class,
        SetType: SetType,
        Cache: LeaderboardSnapshot?,
        ExternalCache: LeaderboardSnapshot?,
        LastExternalPush: number,
        KeyCache: { [string]: { Result: KeyResult, Time: number } }
    },
    Leaderboard
))

export type Entry = {
    key: string,
    userId: number?,
    value: number,
    rank: number
}

export type KeyResult = {
    rank: number?,
    value: number?
}

type LeaderboardData = { [number]: Entry }
type LeaderboardSnapshot = {
    Data: LeaderboardData?,
    LastUpdateTime: number
}

local function processEntries(entries: { any }): { Entry }
    local results = table.create(#entries)
    for i, item in ipairs(entries) do
        local userId = tonumber(item.key)
        results[i] = {
            key = item.key,
            userId = userId,
            value = item.value,
            rank = i
        }
    end
    return results
end

function Leaderboard.new(config: Config?): Class
    local cfg = TableUtil.Merge(DEFAULTS, config or {})
    local stat = config.Stat

    if not stat then
        return
    end

    local name = cfg.DatastoreName and `{LB_KEY}_{cfg.DatastoreName}` or `{LB_KEY}_{stat}`
    local key = `{stat}|{name}`

    local datastore = DataStoreService:GetOrderedDataStore(name, stat)
    local memorystore = MemoryStoreService:GetHashMap(`{LB_KEY}_{stat}`)
    local self = setmetatable({
        Name = key,
        Stat = stat,
        Datastore = datastore,
        MemoryStore = memorystore,
        Communicator = CrossServerCommunicator.new(),
        SetType = cfg.SetType,
        Cache = nil,
        External = cfg.External or false,
        ExternalTopN = cfg.ExternalTopN or 10,
        ExternalCache = nil,
        LastExternalPush = 0,
        KeyCache = {}
    }, Leaderboard) :: Class

    return self
end

function Leaderboard.GetPlayerValue(self: Class, userId: number): number?
    local player = Players:GetPlayerByUserId(userId)
    if not player then
        return nil -- TODO can getAsync
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return nil
    end

    local leaderboardName = self.Name
    local data = playerClass:Get({ "LeaderboardScores", leaderboardName })

    if typeof(data) == "table" then
        return data.Value
    elseif data then
        return data
    end
    return nil
end

function Leaderboard.SetPlayerValue(self: Class, userId: number, value: any): boolean
    local player = Players:GetPlayerByUserId(userId)
    if not player then
        return nil -- TODO can getAsync
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return nil
    end

    local leaderboardName = self.Name
    playerClass:ReconcileSet({ "LeaderboardScores", leaderboardName }, value)
    return true
end

function Leaderboard.GetFromExternalStore(self: Class): LeaderboardData?
    local found, result = ExternalStoreService:Get(`{LB_KEY}{self.Name}`)
    if not found or not result or typeof(result) ~= "table" then
        return nil
    end
    return result.Data
end

function Leaderboard.PushToExternalStore(self: Class, entries: LeaderboardData)
    task.spawn(function()
        ExternalStoreService:Set(`{LB_KEY}{self.Name}`, {
            Data = entries,
            LastUpdateTime = os.time()
        }, { expire = EXTERNAL_EXPIRATION })
    end)
end

function Leaderboard.Get(self: Class, topN: number?, forceUpdate: boolean?): { Entry }
    local data = self:GetCached(topN, forceUpdate)
    return data
end

function Leaderboard.GetKey(self: Class, key: string): KeyResult
    key = tostring(key)
    local ascending = self.SetType == "Min"

    local userId = tonumber(key)
    local current = userId and self:GetPlayerValue(userId) or nil

    -- Serve recent lookups from cache; rank scans are too expensive to repeat
    local recent = self.KeyCache[key]
    if recent and os.time() - recent.Time < KEY_RESULT_CACHE then
        return { rank = recent.Result.rank, value = recent.Result.value or current }
    end

    local function remember(result: KeyResult): KeyResult
        self.KeyCache[key] = { Result = result, Time = os.time() }
        return result
    end

    local cached = self:GetCached(PAGE_SIZE)
    if cached then
        for i, item in ipairs(cached) do
            if item.key == key then
                return remember({ rank = i, value = item.value })
            end
        end
    end

    local success, page = Utils:RetryDatastoreRequest(function()
        return self.Datastore:GetSortedAsync(ascending, PAGE_SIZE)
    end, { RequestType = Enum.DataStoreRequestType.GetSortedAsync, MaxRepeats = 3, RepeatDelay = 2, MaxWait = 10 })

    if not success or not page then
        -- Don't cache failures; a later attempt should be allowed to retry
        return { rank = nil, value = current }
    end

    local firstPage = page:GetCurrentPage()
    for i, item in ipairs(firstPage) do
        if item.key == key then
            return remember({ rank = i, value = item.value })
        end
    end

    if #firstPage == 0 or #firstPage < PAGE_SIZE then
        return remember({ rank = nil, value = current })
    end

    local pages = 1
    local seen = #firstPage
    while pages < MAX_PAGES and not page.IsFinished do
        -- Budget-guarded, paced page walk; the old loop advanced unguarded and could
        -- drain the whole GetSortedAsync budget from a single request
        local advanced = Utils:RetryDatastoreRequest(function()
            page:AdvanceToNextPageAsync()
        end, {
            RequestType = Enum.DataStoreRequestType.GetSortedAsync,
            MaxRepeats = 2,
            RepeatDelay = 1.5,
            MaxWait = 10
        })

        if not advanced then
            break
        end

        pages += 1
        local items = page:GetCurrentPage()

        if #items == 0 then
            break
        end

        for _, item in ipairs(items) do
            seen += 1
            if item.key == key then
                return remember({ rank = seen, value = item.value })
            end
        end

        if #items < PAGE_SIZE then
            break
        end
    end

    return remember({ rank = nil, value = current })
end

function Leaderboard.GetFromDataStore(self: Class, topN: number): LeaderboardData?
    local ascending = self.SetType == "Min"

    local function getSorted()
        return self.Datastore:GetSortedAsync(ascending, topN)
    end

    local leaderboard: LeaderboardData? = nil

    local function collectPages(pages: DataStorePages)
        local combined = {}
        local page = pages:GetCurrentPage()

        for _, entry in page do
            table.insert(combined, entry)
        end

        leaderboard = processEntries(combined)
    end

    -- Budget-aware, gated and exponentially backed off
    local success, pages = Utils:RetryDatastoreRequest(getSorted, {
        RequestType = Enum.DataStoreRequestType.GetSortedAsync,
        MaxRepeats = 3,
        RepeatDelay = 2,
        MaxWait = 20,
        OnCallbackFailed = function(err)
            warn(err)
        end
    })

    if success and pages then
        local ok, err = pcall(collectPages, pages)
        if not ok then
            warn(err)
        end
    end

    return leaderboard
end

function Leaderboard.GetFromMemoryStore(self: Class): LeaderboardSnapshot?
    local key = self.Name
    local function getFromMemory()
        return self.MemoryStore:GetAsync(key)
    end

    local success, result = Utils:RetryUntilSuccess(getFromMemory, {
        MaxRepeats = 3,
        RepeatDelay = 1.5
    })

    if not success then
        return nil
    end

    return result
end

function Leaderboard.TransferToMemoryStoreAsync(self: Class, leaderboardData: LeaderboardData)
    local now = os.time()
    local key = self.Name
    local windowId = math.floor(now / CACHE_REFRESH)
    local lockKey = `{key}_{windowId}`

    local snapshot: LeaderboardSnapshot = {
        Data = leaderboardData,
        LastUpdateTime = now
    }

    local function transfer()
        local function save()
            return self.MemoryStore:SetAsync(key, snapshot, MEMORY_EXPIRATION)
        end

        Utils:RetryUntilSuccessAsync(save)
    end

    -- Fast-fail lock when available: losing the race just means another server is already
    -- publishing the snapshot, so give up immediately instead of spinning MemoryStore for
    -- the full lock timeout
    if self.Communicator.TryExecuteOncePerServer then
        self.Communicator:TryExecuteOncePerServer(lockKey, 0.5, transfer)
    else
        self.Communicator:ExecuteOncePerServer(lockKey, transfer)
    end
end

function Leaderboard.GetCached(self: Class, topN: number?, forceUpdate: boolean?): LeaderboardData?
    topN = math.clamp(topN or 100, 1, MAX_LB_SIZE)
    local now = os.time()

    local useExternal = self.External and topN == self.ExternalTopN
    local cached = self.Cache
    local externalCache = self.ExternalCache
    local needsRefreshed = not cached
        or not cached.Data
        or forceUpdate
        or (now - cached.LastUpdateTime) >= CACHE_REFRESH
        or (cached.TopN or 0) < topN

    if useExternal and not forceUpdate then
        if externalCache and externalCache.Data and (now - externalCache.LastUpdateTime) < CACHE_REFRESH then
            return externalCache.Data
        end

        local external = self:GetFromExternalStore()
        if external then
            self.ExternalCache = { Data = external, LastUpdateTime = now }
            return external
        end
    end

    if not needsRefreshed then
        return cached.Data
    end

    local memory = self:GetFromMemoryStore()
    if memory and typeof(memory) == "table" then
        local msData = memory.Data
        local msTime = memory.LastUpdateTime or 0

        if not forceUpdate and msData and (now - msTime) < CACHE_REFRESH then
            cached = {
                Data = msData,
                LastUpdateTime = msTime,
                TopN = topN
            }

            self.Cache = cached
            return msData
        end
    end

    local fresh = self:GetFromDataStore(topN)
    if fresh then
        self:TransferToMemoryStoreAsync(fresh)
    end

    local existingCache = self.Cache

    if not existingCache or not existingCache.Data or (existingCache.TopN or 0) <= topN then
        cached = {
            Data = fresh,
            LastUpdateTime = now,
            TopN = topN
        }
        self.Cache = cached
    end

    return fresh
end

function Leaderboard.ShouldUpdate(self: Class, current: number?, new: number): boolean
    if not current then
        return true
    end

    if self.SetType == "Max" then
        return new > current
    else
        return new < current
    end
end

function Leaderboard.Update(self: Class, key: string, value: number): boolean
    local now = os.time()
    if not Utils:VerifyNumber(value, 1, Information.MaxSafeNumber) then
        return false
    end

    value = math.round(value)
    key = tostring(key)

    local isGuildLeaderboard = self.Stat == "GuildExp" or self.Stat == "GuildGoldDonated"
    local userId = not isGuildLeaderboard and tonumber(key) or nil
    local player = userId and Players:GetPlayerByUserId(userId)
    local current = player and self:GetPlayerValue(userId) or nil

    if not isGuildLeaderboard and not Information:IsUserAllowedToLeaderboard(userId) then
        return false
    end

    if player and current then
        if not self:ShouldUpdate(current, value) then
            return false
        end
    end

    -- Cheap pre-filter against the cached leaderboard: when the board is full and this
    -- score can't crack the bottom entry, skip the datastore write entirely - which is
    -- almost every score. The cached bottom only moves in the direction that makes this
    -- check conservative, so staleness is safe.
    local cachedTop = self.Cache and self.Cache.Data
    if cachedTop and #cachedTop >= MAX_LB_SIZE then
        local bottom = cachedTop[#cachedTop]
        if bottom and typeof(bottom.value) == "number" and not self:ShouldUpdate(bottom.value, value) then
            -- Players already on the board still refresh their own entry
            local onBoard = false
            for _, entry in cachedTop do
                if entry.key == key then
                    onBoard = true
                    break
                end
            end
            if not onBoard then
                return false
            end
        end
    end

    -- Single paced path: budget wait, write gate and exponential backoff all live inside
    -- RetryDatastoreRequest (the old code only budget-checked, then retried the write
    -- unpaced every 0.5s)
    local success, newValue = Utils:RetryDatastoreRequest(function()
        return self.Datastore:UpdateAsync(key, function(old: number?)
            local cur = typeof(old) == "number" and old or nil
            if self.SetType == "Max" then
                return cur and math.max(cur, value) or value
            else
                return cur and math.min(cur, value) or value
            end
        end)
    end, { RequestType = Enum.DataStoreRequestType.UpdateAsync, MaxRepeats = 3, RepeatDelay = 2, MaxWait = 45 })

    if not success or not newValue or typeof(newValue) ~= "number" then
        return false
    end

    if player then
        self:SetPlayerValue(userId, newValue)
    end

    if self.External and (os.time() - self.LastExternalPush) >= CACHE_REFRESH then
        self.LastExternalPush = os.time()
        local entries = self:GetCached(self.ExternalTopN, true)
        self:PushToExternalStore(entries or {})
    end

    return true
end

return Leaderboard
