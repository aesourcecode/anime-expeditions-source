local DataStoreService = require(game.ServerStorage.Modules.CloudServices).DataStoreService

local DatastoreRetry = require(script.Parent.DatastoreRetry)

local BRACKET_TEAM_CAP = 100
local BRACKET_NAME = "BRACKETS"

-- Counter writes are sharded across several keys: with hundreds of servers all flushing
-- into ONE shared key, the per-key write limit produces a constant stream of
-- KeyThrottled. Each server picks one shard for its whole lifetime; reads merge every
-- shard (plus the legacy unsharded key for old data).
local SHARD_COUNT = 4
local SERVER_SHARD = math.random(1, SHARD_COUNT)

local BRACKET_CACHE_TTL = 120
local FAILED_CACHE_RETRY = 20
local FETCH_WAIT_TIMEOUT = 25

-- Lazy flush: bracket counts are advisory, they don't need to be fresh. Long interval +
-- wide jitter desyncs servers so the shard keys stay calm.
local COUNTER_FLUSH_INTERVAL = 90
local COUNTER_FLUSH_JITTER = 60

local ActiveBrackets = {}
local flushLoopStarted = false

local TournamentBrackets = {}
TournamentBrackets.__index = TournamentBrackets

export type Class = typeof(setmetatable(
    {} :: {
        Params: any,
        Datastores: { [string]: DataStore },
        BracketDataCache: { [string]: { Counts: { [string]: number }, Time: number } },
        PendingDeltas: { [string]: { Datastore: DataStore, Deltas: { [string]: number } } },
        PendingFetches: { [string]: boolean }
    },
    TournamentBrackets
))

local function flushPendingTable(pendingDeltas)
    -- Snapshot the keys first: the datastore calls below yield, and new stores can be
    -- added to the table meanwhile (mutating a table mid-iteration is UB)
    local names = {}
    for name in pendingDeltas do
        table.insert(names, name)
    end

    for _, name in names do
        local pending = pendingDeltas[name]
        local deltas = pending and pending.Deltas
        if not deltas or not next(deltas) then
            continue
        end
        pending.Deltas = {}

        local success = DatastoreRetry.Request(function()
            pending.Datastore:UpdateAsync(`{BRACKET_NAME}_S{SERVER_SHARD}`, function(old)
                old = old or {}
                for key, delta in deltas do
                    old[key] = math.max((tonumber(old[key]) or 0) + delta, 0)
                end
                return old
            end)
        end, { RequestType = Enum.DataStoreRequestType.SetIncrementAsync, MaxWait = 20, MaxRepeats = 2 })

        if not success then
            -- Merge back so the counts are retried on the next flush
            for key, delta in deltas do
                pending.Deltas[key] = (pending.Deltas[key] or 0) + delta
            end
        elseif not next(pending.Deltas) then
            -- Fully delivered and nothing new queued: drop the entry so old-season stores
            -- don't accumulate forever
            pendingDeltas[name] = nil
        end
    end
end

local function flushAll()
    -- Same snapshot rule: instances can be created/destroyed while a flush yields
    local instances = {}
    for _, brackets in ActiveBrackets do
        table.insert(instances, brackets)
    end

    for _, brackets in instances do
        -- Dispatch through the method so wrappers/hooks see periodic flushes too; both
        -- fields are nil once an instance is destroyed
        if brackets.PendingDeltas and brackets.FlushPendingDeltas then
            brackets:FlushPendingDeltas()
        end
    end
end

local function startFlushLoop()
    if flushLoopStarted then
        return
    end
    flushLoopStarted = true

    task.spawn(function()
        while true do
            -- Jitter desyncs flushes across servers so they don't hit the shard together
            task.wait(COUNTER_FLUSH_INTERVAL + math.random() * COUNTER_FLUSH_JITTER)
            flushAll()
        end
    end)

    game:BindToClose(function()
        -- Deploy shutdowns close many servers at once; a few seconds of jitter keeps the
        -- simultaneous flushes from piling onto the shard keys
        task.wait(math.random() * 5)
        flushAll()
    end)
end

function TournamentBrackets.new(params: any): Class
    local id = params.Id
    if ActiveBrackets[id] then
        return ActiveBrackets[id]
    end

    local self = setmetatable({
        Params = params,
        Datastores = {},
        BracketDataCache = {},
        PendingDeltas = {},
        PendingFetches = {}
    }, TournamentBrackets)

    ActiveBrackets[id] = self
    startFlushLoop()
    return self
end

function TournamentBrackets.Get(id: string): Class?
    return ActiveBrackets[id]
end

-- One flush pass: merges every pending bracket delta into the datastore, at most one
-- UpdateAsync per dirty counter store
function TournamentBrackets.FlushPendingDeltas(self: Class)
    flushPendingTable(self.PendingDeltas)
end

function TournamentBrackets.FlushCounters(self: Class)
    self:FlushPendingDeltas()
end

-- Legacy API name kept for older call sites and tests
function TournamentBrackets.SnapshotToData(self: Class)
    self:FlushPendingDeltas()
end

-- Key inside the counter datastore that THIS server writes its counts to
function TournamentBrackets.GetBracketStoreName(self: Class): string
    return `{BRACKET_NAME}_S{SERVER_SHARD}`
end

function TournamentBrackets.Reset(self: Class)
    -- Pending deltas are intentionally KEPT: entries are keyed by full store name, so
    -- old-season/old-key deltas keep flushing through the jittered periodic loop.
    -- Flushing here would make every server hit the same counter key within the same
    -- second on season rollover (all servers Reset simultaneously), causing a
    -- cluster-wide KeyThrottled spike.
    table.clear(self.BracketDataCache)
    table.clear(self.PendingFetches)
    table.clear(self.Datastores)
end

function TournamentBrackets.Destroy(self: Class)
    ActiveBrackets[self.Params.Id] = nil

    local pending = self.PendingDeltas
    if next(pending) then
        -- Destroy fires simultaneously across the cluster at MaxSeasons cutoff; jitter
        -- the final flush instead of stampeding the shard key
        task.delay(math.random() * 20, flushPendingTable, pending)
    end

    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

-- Datastore accessor

function TournamentBrackets._counterStoreName(self: Class, season: number?, dataKey: string?): string
    local s = season or self.Params:GetCurrentSeason()
    local key = dataKey or self.Params:GetDataKey(s)
    return `C_{key}_{self.Params.Id}_{s}`
end

function TournamentBrackets.GetCounterDatastore(self: Class, season: number?, dataKey: string?)
    local name = self:_counterStoreName(season, dataKey)
    if not self.Datastores[name] then
        self.Datastores[name] = DataStoreService:GetDataStore(name)
    end
    return self.Datastores[name]
end

-- Bracket data (shared cached fetch for counts & open brackets)

function TournamentBrackets._getBracketData(self: Class, season: number, dataKey: string): { [string]: number }?
    local cacheKey = `{season}_{dataKey}`
    local cached = self.BracketDataCache[cacheKey]
    if cached and os.clock() - cached.Time < BRACKET_CACHE_TTL then
        return cached.Counts
    end

    -- Collapse concurrent requests (player join bursts) into one fetch pass
    if self.PendingFetches[cacheKey] then
        local start = os.clock()
        while self.PendingFetches and self.PendingFetches[cacheKey] and os.clock() - start < FETCH_WAIT_TIMEOUT do
            task.wait(0.1)
        end
        local refreshed = self.BracketDataCache and self.BracketDataCache[cacheKey]
        return refreshed and refreshed.Counts
    end
    self.PendingFetches[cacheKey] = true

    local ok, counts = pcall(function()
        local datastore = self:GetCounterDatastore(season, dataKey)

        -- Merge the legacy unsharded key plus every shard
        local keys = { BRACKET_NAME }
        for shard = 1, SHARD_COUNT do
            table.insert(keys, `{BRACKET_NAME}_S{shard}`)
        end

        local merged = {}
        local anySuccess = false
        for _, storeKey in keys do
            local success, result = DatastoreRetry.Request(function()
                return datastore:GetAsync(storeKey)
            end, { RequestType = Enum.DataStoreRequestType.GetAsync, MaxRepeats = 2, MaxWait = 15 })

            if success then
                anySuccess = true
                for k, v in (result or {}) do
                    local key = tostring(k)
                    merged[key] = (merged[key] or 0) + (tonumber(v) or 0)
                end
            end
        end

        if not anySuccess then
            return nil
        end
        return merged
    end)

    if self.PendingFetches then
        self.PendingFetches[cacheKey] = nil
    end
    if not ok then
        counts = nil
    end

    if not counts then
        warn(`Failed to get bracket data for {self.Params.Id}`)
        if cached then
            -- Keep serving the stale counts, but retry sooner than a full TTL
            cached.Time = os.clock() - BRACKET_CACHE_TTL + FAILED_CACHE_RETRY
            return cached.Counts
        end
        return nil
    end

    -- Overlay this server's unflushed deltas so local joins are reflected immediately
    local pending = self.PendingDeltas[self:_counterStoreName(season, dataKey)]
    if pending then
        for key, delta in pending.Deltas do
            counts[key] = math.max((counts[key] or 0) + delta, 0)
        end
    end

    self.BracketDataCache[cacheKey] = { Counts = counts, Time = os.clock() }
    return counts
end

-- Bracket management

function TournamentBrackets.GetOpenBrackets(self: Class, season: number?, dataKey: string?): { number }?
    local maxBrackets = self.Params.MaxBrackets
    if maxBrackets == 1 then
        return
    end

    local season = season or self.Params:GetCurrentSeason()
    local dataKey = dataKey or self.Params:GetDataKey(season)

    local counts = self:_getBracketData(season, dataKey) or {}
    local baseCount = maxBrackets or 3

    -- Every bracket from 1 up to the highest one ever opened is a candidate; brackets
    -- absent from the counts are simply empty, not closed
    local maxBracket = baseCount
    for bracketNum in counts do
        local bracketId = tonumber(bracketNum)
        -- Valid finite number only (guards NaN/inf from corrupted keys)
        if not bracketId or bracketId ~= bracketId or bracketId == math.huge or bracketId == -math.huge then
            continue
        end
        if bracketId > maxBracket then
            maxBracket = bracketId
        end
    end

    local available = {}
    for bracketId = 1, maxBracket do
        local counter = counts[tostring(bracketId)] or 0
        if counter < BRACKET_TEAM_CAP then
            table.insert(available, bracketId)
        end
    end

    -- Keep opening fresh brackets as the existing ones fill up
    while #available < math.min(3, baseCount) do
        maxBracket += 1
        table.insert(available, maxBracket)
    end

    return available
end

function TournamentBrackets.GetRandomBracket(self: Class, season: number?, dataKey: string?, rngSeed: number): string
    local available = self:GetOpenBrackets(season, dataKey)
    if not available or #available == 0 then
        return "1"
    end

    local random = Random.new(rngSeed)
    return tostring(available[random:NextInteger(1, #available)])
end

function TournamentBrackets.GetTeamCounts(self: Class, season: number?, dataKey: string?): { [string]: number }
    local season = season or self.Params:GetCurrentSeason()
    local dataKey = dataKey or self.Params:GetDataKey(season)
    return self:_getBracketData(season, dataKey) or {}
end

-- Counters (batched; flushed periodically and on close)

function TournamentBrackets._addCounterDelta(
    self: Class,
    bracketName: string,
    delta: number,
    season: number?,
    dataKey: string?
)
    local season = season or self.Params:GetCurrentSeason()
    local dataKey = dataKey or self.Params:GetDataKey(season)
    local name = self:_counterStoreName(season, dataKey)

    local pending = self.PendingDeltas[name]
    if not pending then
        pending = { Datastore = self:GetCounterDatastore(season, dataKey), Deltas = {} }
        self.PendingDeltas[name] = pending
    end

    local key = tostring(bracketName)
    local newDelta = (pending.Deltas[key] or 0) + delta
    -- A delta that nets out to zero needs no write at all
    pending.Deltas[key] = newDelta ~= 0 and newDelta or nil

    -- Keep cached counts consistent so bracket caps react without a refetch
    local cached = self.BracketDataCache[`{season}_{dataKey}`]
    if cached then
        cached.Counts[key] = math.max((cached.Counts[key] or 0) + delta, 0)
    end
end

function TournamentBrackets.IncrementCounter(self: Class, bracketName: string, season: number?, dataKey: string?)
    self:_addCounterDelta(bracketName, 1, season, dataKey)
end

function TournamentBrackets.DecrementCounter(self: Class, bracketName: string, season: number?, dataKey: string?)
    self:_addCounterDelta(bracketName, -1, season, dataKey)
end

return TournamentBrackets
