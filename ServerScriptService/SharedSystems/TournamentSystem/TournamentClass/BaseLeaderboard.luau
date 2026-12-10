local ServerStorage = game:GetService("ServerStorage")

local ExternalStoreService = require(ServerStorage.Modules.ExternalStoreService)

local LEADERBOARD_UPDATE_TIME = 60 * 10
local GLOBAL_BRACKET_NAME = "_GLOBAL"

-- When another server holds the refresh lock, serve stale data and recheck the shared
-- snapshot after this many seconds instead of hammering the datastore.
local STALE_RETRY_DELAY = 60
-- Backoff after a failed datastore fetch before trying again.
local FAILED_RETRY_DELAY = 45
-- Keep shared snapshots only a few refresh windows: idle brackets drop out of the store
-- instead of sitting in MemoryStore for days.
local SNAPSHOT_EXPIRE = LEADERBOARD_UPDATE_TIME * 3
-- How long a thread waits on another thread's in-flight fetch for the same key.
local FETCH_WAIT_TIMEOUT = 20
-- Polls for the winning server's snapshot at a cold start before self-fetching.
local SNAPSHOT_POLL_ATTEMPTS = 3
local SNAPSHOT_POLL_DELAY = 2

local ActiveLeaderboards = {}

local TournamentLeaderboard = {}
TournamentLeaderboard.__index = TournamentLeaderboard

export type LeaderboardEntry = { key: string, value: number }
export type LeaderboardData = { [number]: LeaderboardEntry }

export type Class = typeof(setmetatable(
    {} :: {
        Params: any,
        Datastore: any,
        Brackets: any,
        Communicator: any,
        CachedLeaderboards: { [string]: { [string]: { Data: LeaderboardData?, LastUpdateTime: number } } },
        PendingFetches: { [string]: boolean }
    },
    TournamentLeaderboard
))

function TournamentLeaderboard.new(params: any, datastore: any, brackets: any, communicator: any): Class
    local id = params.Id
    if ActiveLeaderboards[id] then
        return ActiveLeaderboards[id]
    end

    local self = setmetatable({
        Params = params,
        Datastore = datastore,
        Brackets = brackets,
        Communicator = communicator,
        CachedLeaderboards = {},
        PendingFetches = {}
    }, TournamentLeaderboard)

    ActiveLeaderboards[id] = self
    return self
end

function TournamentLeaderboard.Get(id: string): Class?
    return ActiveLeaderboards[id]
end

function TournamentLeaderboard.Reset(self: Class)
    table.clear(self.CachedLeaderboards)
    table.clear(self.PendingFetches)
end

function TournamentLeaderboard.Destroy(self: Class)
    ActiveLeaderboards[self.Params.Id] = nil
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

-- Cache

function TournamentLeaderboard._getCacheEntry(self: Class, season: number, bracketName: string, dataKey: string)
    local cachedSeason = self.CachedLeaderboards[tostring(season)]
    return cachedSeason and cachedSeason[`{bracketName}_{dataKey}`]
end

function TournamentLeaderboard._store(
    self: Class,
    season: number,
    bracketName: string,
    dataKey: string,
    data: LeaderboardData?,
    updateTime: number
)
    local seasonKey = tostring(season)
    if not self.CachedLeaderboards[seasonKey] then
        self.CachedLeaderboards[seasonKey] = {}
    end
    self.CachedLeaderboards[seasonKey][`{bracketName}_{dataKey}`] = { Data = data, LastUpdateTime = updateTime }
end

function TournamentLeaderboard.LeaderboardGetCached(
    self: Class,
    season: number,
    bracketName: string,
    forceUpdate: boolean?,
    dataKey: string
): LeaderboardData?
    local now = os.time()
    local entry = self:_getCacheEntry(season, bracketName, dataKey)

    local needsRefresh = not entry or forceUpdate or (now - entry.LastUpdateTime) >= LEADERBOARD_UPDATE_TIME

    if not needsRefresh then
        return entry.Data
    end

    local dataKey = dataKey or self.Params:GetDataKey(season)
    local pendingKey = `{season}/{bracketName}/{dataKey}`

    -- Another thread on this server is already refreshing this leaderboard: wait for it
    if self.PendingFetches[pendingKey] then
        local start = os.clock()
        while self.PendingFetches and self.PendingFetches[pendingKey] and os.clock() - start < FETCH_WAIT_TIMEOUT do
            task.wait(0.1)
        end
        local refreshed = self:_getCacheEntry(season, bracketName, dataKey)
        return (refreshed and refreshed.Data) or (entry and entry.Data)
    end

    self.PendingFetches[pendingKey] = true
    local ok, data = pcall(function()
        return self:_refresh(season, bracketName, dataKey, forceUpdate, entry)
    end)
    if self.PendingFetches then
        self.PendingFetches[pendingKey] = nil
    end

    if not ok then
        warn(`[TournamentLeaderboard] refresh failed:`, data)
        return entry and entry.Data
    end
    return data
end

function TournamentLeaderboard._refresh(
    self: Class,
    season: number,
    bracketName: string,
    dataKey: string,
    forceUpdate: boolean?,
    staleEntry
): LeaderboardData?
    -- Forced refresh always goes straight to the datastore
    if forceUpdate then
        local fresh = self.Datastore:GetSortedBracket(season, bracketName, dataKey)
        if fresh then
            self:LeaderboardTransferToMemoryStoreAsync(season, bracketName, fresh, dataKey)
            self:_store(season, bracketName, dataKey, fresh, os.time())
            return fresh
        end
        self:_store(
            season,
            bracketName,
            dataKey,
            staleEntry and staleEntry.Data,
            os.time() - LEADERBOARD_UPDATE_TIME + FAILED_RETRY_DELAY
        )
        return staleEntry and staleEntry.Data
    end

    -- 1) Shared snapshot: one server refreshes per window, everyone else reads this
    local snapshot = self:LeaderboardGetFromMemoryStore(season, bracketName, dataKey)
    if typeof(snapshot) == "table" and snapshot.Data ~= nil then
        local snapshotTime = snapshot.LastUpdateTime or 0
        if os.time() - snapshotTime < LEADERBOARD_UPDATE_TIME then
            self:_store(season, bracketName, dataKey, snapshot.Data, snapshotTime)
            return snapshot.Data
        end
        -- Expired snapshot still beats nothing if we lose the refresh race below
        staleEntry = { Data = snapshot.Data, LastUpdateTime = snapshotTime }
    end

    -- 2) Snapshot stale or missing: only ONE server hits the datastore per window
    local baseKey = self.Params:GetDataStoreName(season, bracketName, dataKey)
    local windowId = math.floor(os.time() / LEADERBOARD_UPDATE_TIME)
    local lockKey = `{baseKey}_{windowId}`

    local fetched: LeaderboardData? = nil
    local function lockedRefresh()
        fetched = self.Datastore:GetSortedBracket(season, bracketName, dataKey)
        if fetched then
            self:LeaderboardTransferToMemoryStoreAsync(season, bracketName, fetched, dataKey)
        end
    end

    -- TryExecuteOncePerServer (fast-fail lock) may not exist on older
    -- CrossServerCommunicator builds; fall back to the blocking variant
    local acquired
    if self.Communicator.TryExecuteOncePerServer then
        acquired = self.Communicator:TryExecuteOncePerServer(lockKey, 0.5, lockedRefresh)
    else
        acquired = self.Communicator:ExecuteOncePerServer(lockKey, lockedRefresh)
    end

    if acquired then
        if fetched then
            self:_store(season, bracketName, dataKey, fetched, os.time())
            return fetched
        end
        -- Datastore fetch failed: keep serving what we have, retry shortly
        self:_store(
            season,
            bracketName,
            dataKey,
            staleEntry and staleEntry.Data,
            os.time() - LEADERBOARD_UPDATE_TIME + FAILED_RETRY_DELAY
        )
        return staleEntry and staleEntry.Data
    end

    -- 3) Lost the race: serve stale data and recheck the snapshot soon
    if staleEntry and staleEntry.Data ~= nil then
        self:_store(
            season,
            bracketName,
            dataKey,
            staleEntry.Data,
            os.time() - LEADERBOARD_UPDATE_TIME + STALE_RETRY_DELAY
        )
        return staleEntry.Data
    end

    -- 4) Nothing cached anywhere (cold start): give the winning server a moment to
    --    publish its snapshot before falling back to our own datastore fetch
    for _ = 1, SNAPSHOT_POLL_ATTEMPTS do
        task.wait(SNAPSHOT_POLL_DELAY)
        local polled = self:LeaderboardGetFromMemoryStore(season, bracketName, dataKey)
        if typeof(polled) == "table" and polled.Data ~= nil then
            local polledTime = polled.LastUpdateTime or 0
            if os.time() - polledTime < LEADERBOARD_UPDATE_TIME then
                self:_store(season, bracketName, dataKey, polled.Data, polledTime)
                return polled.Data
            end
        end
    end

    local fresh = self.Datastore:GetSortedBracket(season, bracketName, dataKey)
    if fresh then
        self:_store(season, bracketName, dataKey, fresh, os.time())
        return fresh
    end
    self:_store(season, bracketName, dataKey, nil, os.time() - LEADERBOARD_UPDATE_TIME + FAILED_RETRY_DELAY)
    return nil
end

function TournamentLeaderboard.LeaderboardRefresh(self: Class, season: number, bracketName: string): LeaderboardData?
    return self:LeaderboardGetCached(season, bracketName, true)
end

function TournamentLeaderboard.LeaderboardTransferToMemoryStoreAsync(
    self: Class,
    season: number,
    bracketName: string,
    leaderboardData: LeaderboardData?,
    dataKey: string
)
    if leaderboardData == nil then
        return
    end

    local baseKey = self.Params:GetDataStoreName(season, bracketName, dataKey)
    local snapshot = {
        Data = leaderboardData,
        LastUpdateTime = os.time()
    }

    local ok, err = pcall(function()
        ExternalStoreService:Set(baseKey, snapshot, { expire = SNAPSHOT_EXPIRE })
    end)
    if not ok then
        warn("[TournamentLeaderboard] ExternalStore transfer failed:", err)
    end
end

function TournamentLeaderboard.LeaderboardGetFromMemoryStore(
    self: Class,
    season: number,
    bracketName: string,
    dataKey: string
): any
    local key = self.Params:GetDataStoreName(season, bracketName, dataKey)

    local ok, found, value = pcall(function()
        return ExternalStoreService:Get(key)
    end)
    if not ok then
        warn("[TournamentLeaderboard] ExternalStore read failed for key:", key, found)
        return nil
    end
    if not found then
        return nil
    end
    return value
end

-- Placement

function TournamentLeaderboard.GetTeamPlacementInBracket(
    self: Class,
    season: number,
    bracketName: string,
    teamKey: string,
    dataKey: string
): number?
    local leaderboard = self:LeaderboardGetCached(season, bracketName, false, dataKey)
    if not leaderboard then
        return nil
    end

    for i, entry in leaderboard do
        if entry.key == teamKey then
            return i
        end
    end

    return nil
end

function TournamentLeaderboard.GetTeamGlobalPlacement(
    self: Class,
    season: number,
    teamKey: string,
    dataKey: string
): number?
    return self:GetTeamPlacementInBracket(season, GLOBAL_BRACKET_NAME, teamKey, dataKey)
end

function TournamentLeaderboard.GetTeamPlacementInfo(
    self: Class,
    season: number,
    bracketName: string,
    teamKey: string,
    dataKey: string
): (number?, number?, number?, number)
    local leaderboard = self:LeaderboardGetCached(season, bracketName, true, dataKey)
    local globalLeaderboard = self:LeaderboardGetCached(season, GLOBAL_BRACKET_NAME, true, dataKey)

    local bracketRank: number? = nil
    if leaderboard then
        for i, entry in leaderboard do
            if entry.key == teamKey then
                bracketRank = i
                break
            end
        end
    end

    local globalRank: number? = nil
    if globalLeaderboard then
        for i, entry in globalLeaderboard do
            if entry.key == teamKey then
                globalRank = i
                break
            end
        end
    end

    -- Team count comes from the leaderboard itself (teams that actually scored), not the
    -- eventually-consistent bracket counter - that counter stays reserved for
    -- GetOpenBrackets, where "advisory, may lag" is an acceptable property.
    local teamCount = leaderboard and #leaderboard or 0

    local percentile: number? = nil
    if bracketRank and teamCount > 0 then
        percentile = ((teamCount - bracketRank + 1) / teamCount) * 100
    end

    return globalRank, bracketRank, percentile, teamCount

    -- local globalRank = self:GetTeamGlobalPlacement(season, teamKey, dataKey) local
    -- bracketRank = self:GetTeamPlacementInBracket(season, bracketName, teamKey, dataKey)

    -- local counts = self.Brackets:GetTeamCounts(season, dataKey) local teamCount =
    -- counts[tostring(bracketName)] or 0

    -- local percentile: number? = nil if bracketRank and teamCount > 0 then percentile =
    -- ((teamCount - bracketRank + 1) / teamCount) * 100 end

    -- return globalRank, bracketRank, percentile, teamCount
end

return TournamentLeaderboard
