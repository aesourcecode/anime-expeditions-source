local DataStoreService = require(game.ServerStorage.Modules.CloudServices).DataStoreService

local DatastoreRetry = require(script.Parent.DatastoreRetry)

local GLOBAL_BRACKET_NAME = "_GLOBAL"

-- Team entries barely change and are only written from the server the team plays on, so
-- short-lived read caching is safe and removes the vast majority of GetAsync calls.
local TEAM_CACHE_TTL = 90
local TEAM_CACHE_SWEEP_SIZE = 500

-- A bracket is capped at ~100 teams (1 page); hard-bound pagination so one leaderboard
-- refresh can never drain the whole GetSortedAsync budget.
local MAX_BRACKET_PAGES = 10

local ActiveDatastores = {}

local TournamentDatastore = {}
TournamentDatastore.__index = TournamentDatastore

export type TeamData = {
    HighestScore: number,
    BracketName: string,
    Key: string
}

export type Class = typeof(setmetatable(
    {} :: {
        Params: any,
        Datastores: { [string]: DataStore | OrderedDataStore },
        TeamCache: { [string]: { Value: TeamData?, Time: number } },
        PendingReads: { [string]: boolean },
        _teamCacheSize: number
    },
    TournamentDatastore
))

function TournamentDatastore.new(params: any): Class
    local id = params.Id
    if ActiveDatastores[id] then
        return ActiveDatastores[id]
    end

    local self = setmetatable({
        Params = params,
        Datastores = {},
        TeamCache = {},
        PendingReads = {},
        _teamCacheSize = 0
    }, TournamentDatastore)

    ActiveDatastores[id] = self
    return self
end

function TournamentDatastore.Get(id: string): Class?
    return ActiveDatastores[id]
end

function TournamentDatastore.Reset(self: Class)
    table.clear(self.Datastores)
    table.clear(self.TeamCache)
    table.clear(self.PendingReads)
    self._teamCacheSize = 0
end

function TournamentDatastore.Destroy(self: Class)
    ActiveDatastores[self.Params.Id] = nil
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

-- Datastore accessors

function TournamentDatastore.GetDataStore(
    self: Class,
    season: number,
    bracketName: string,
    dataKey: string
): (DataStore, string)
    local name = self.Params:GetDataStoreName(season, bracketName, dataKey)
    if not self.Datastores[name] then
        self.Datastores[name] = DataStoreService:GetDataStore(name)
    end
    return self.Datastores[name], name
end

function TournamentDatastore.GetOrderedDataStore(self: Class, season: number, bracketName: string, dataKey: string)
    local name = `Ordered_{self.Params:GetDataStoreName(season, bracketName, dataKey)}`
    if not self.Datastores[name] then
        self.Datastores[name] =
            DataStoreService:GetOrderedDataStore(self.Params:GetDataStoreName(season, bracketName, dataKey))
    end
    return self.Datastores[name]
end

-- Team data cache

function TournamentDatastore._cacheTeamData(self: Class, cacheKey: string, data: TeamData?)
    if not self.TeamCache[cacheKey] then
        self._teamCacheSize += 1
        if self._teamCacheSize > TEAM_CACHE_SWEEP_SIZE then
            self:_sweepTeamCache()
        end
    end
    self.TeamCache[cacheKey] = { Value = data, Time = os.clock() }
end

function TournamentDatastore._sweepTeamCache(self: Class)
    local now = os.clock()
    local size = 0
    for key, entry in self.TeamCache do
        if now - entry.Time >= TEAM_CACHE_TTL then
            self.TeamCache[key] = nil
        else
            size += 1
        end
    end
    self._teamCacheSize = size
end

-- Team data

function TournamentDatastore.GetTeamData(
    self: Class,
    bracketName: string,
    teamKey: string,
    season: number?,
    dataKey: string
): (TeamData?, boolean)
    local season = season or self.Params:GetCurrentSeason()
    local datastore, name = self:GetDataStore(season, bracketName, dataKey)

    local cacheKey = name .. "/" .. teamKey
    local cached = self.TeamCache[cacheKey]
    if cached and os.clock() - cached.Time < TEAM_CACHE_TTL then
        return cached.Value, true
    end

    -- Collapse concurrent reads of the same team into one request
    if self.PendingReads[cacheKey] then
        local start = os.clock()
        while self.PendingReads and self.PendingReads[cacheKey] and os.clock() - start < 10 do
            task.wait(0.05)
        end
        local refreshed = self.TeamCache[cacheKey]
        if refreshed and os.clock() - refreshed.Time < TEAM_CACHE_TTL then
            return refreshed.Value, true
        end
        cached = refreshed or cached
    end

    self.PendingReads[cacheKey] = true
    local success, data = DatastoreRetry.Request(function()
        return datastore:GetAsync(teamKey)
    end, { RequestType = Enum.DataStoreRequestType.GetAsync })
    if self.PendingReads then
        self.PendingReads[cacheKey] = nil
    end

    if not success then
        if cached then
            -- Serve the last known value instead of failing outright
            return cached.Value, true
        end
        return nil, false
    end

    self:_cacheTeamData(cacheKey, data)
    return data, true
end

function TournamentDatastore.SetTeamData(
    self: Class,
    bracketName: string,
    teamKey: string,
    data: TeamData?,
    season: number?,
    dataKey: string
): boolean
    local season = season or self.Params:GetCurrentSeason()
    local datastore, name = self:GetDataStore(season, bracketName, dataKey)

    local success = DatastoreRetry.Request(function()
        if data == nil then
            datastore:RemoveAsync(teamKey)
        else
            datastore:SetAsync(teamKey, data)
        end
    end, { RequestType = Enum.DataStoreRequestType.SetIncrementAsync })

    if success then
        self:_cacheTeamData(name .. "/" .. teamKey, data)
    end
    return success == true
end

function TournamentDatastore.RemoveTeamData(
    self: Class,
    bracketName: string,
    teamKey: string,
    season: number?,
    dataKey: string
)
    local season = season or self.Params:GetCurrentSeason()
    local datastore, name = self:GetDataStore(season, bracketName, dataKey)

    local success = DatastoreRetry.Request(function()
        datastore:RemoveAsync(teamKey)
    end, { RequestType = Enum.DataStoreRequestType.SetIncrementAsync })

    if success then
        self:_cacheTeamData(name .. "/" .. teamKey, nil)
    end

    -- Ordered-store cleanup is display-only; spread it out instead of bursting three
    -- writes back to back on the same action
    local ordered = self:GetOrderedDataStore(season, bracketName, dataKey)
    local globalOrdered = self:GetOrderedDataStore(season, GLOBAL_BRACKET_NAME, dataKey)
    task.delay(math.random() * 4, function()
        DatastoreRetry.Request(function()
            ordered:RemoveAsync(teamKey)
        end, { RequestType = Enum.DataStoreRequestType.SetIncrementSortedAsync })

        DatastoreRetry.Request(function()
            globalOrdered:RemoveAsync(teamKey)
        end, { RequestType = Enum.DataStoreRequestType.SetIncrementSortedAsync })
    end)
end

function TournamentDatastore.SaveTeamScore(
    self: Class,
    bracketName: string,
    teamKey: string,
    newScore: number,
    currentHighest: number,
    season: number?,
    dataKey: string
): boolean
    local newScore = math.round(newScore)
    if currentHighest >= newScore then
        return false
    end

    local season = season or self.Params:GetCurrentSeason()
    local datastore, name = self:GetDataStore(season, bracketName, dataKey)

    local success, newData = DatastoreRetry.Request(function()
        return datastore:UpdateAsync(teamKey, function(old)
            old = old or { HighestScore = newScore }

            if old.HighestScore >= newScore then
                return old
            end

            old.HighestScore = newScore

            return old
        end)
    end, { RequestType = Enum.DataStoreRequestType.SetIncrementAsync, MaxRepeats = 5, OnCallbackFailed = warn })

    if not success or typeof(newData) ~= "table" then
        return false
    end

    self:_cacheTeamData(name .. "/" .. teamKey, newData)

    -- Only mirror to the ordered stores if the datastore actually holds our score; a
    -- concurrent higher submission must not be overwritten with a lower one
    if newData.HighestScore ~= newScore then
        return false
    end

    -- The ordered mirrors only feed leaderboards (refreshed on a minutes-long cycle), so
    -- they don't need to land instantly. Defer them with jitter to spread the game-end
    -- write burst; the gate in DatastoreRetry paces them.
    local ordered = self:GetOrderedDataStore(season, bracketName, dataKey)
    local globalOrdered = self:GetOrderedDataStore(season, GLOBAL_BRACKET_NAME, dataKey)
    task.delay(math.random() * 4, function()
        DatastoreRetry.Request(function()
            ordered:SetAsync(teamKey, newScore)
        end, { RequestType = Enum.DataStoreRequestType.SetIncrementSortedAsync })

        DatastoreRetry.Request(function()
            globalOrdered:SetAsync(teamKey, newScore)
        end, { RequestType = Enum.DataStoreRequestType.SetIncrementSortedAsync })
    end)

    return true
end

-- Sorted bracket pages

function TournamentDatastore.GetSortedBracket(self: Class, season: number, bracketName: string, dataKey: string)
    local dataStore = self:GetOrderedDataStore(season, bracketName, dataKey)

    local success, pages = DatastoreRetry.Request(function()
        return dataStore:GetSortedAsync(false, 100)
    end, {
        RequestType = Enum.DataStoreRequestType.GetSortedAsync,
        MaxRepeats = 5,
        RepeatDelay = 2,
        OnCallbackFailed = function(errorMsg)
            warn(`GetSortedBracket failed: `, errorMsg)
        end
    })

    if not success or not pages then
        return nil
    end

    local combined = {}
    for _, entry in pages:GetCurrentPage() do
        table.insert(combined, entry)
    end

    if bracketName ~= GLOBAL_BRACKET_NAME then
        local pageCount = 1
        while not pages.IsFinished and pageCount < MAX_BRACKET_PAGES do
            local advanced = DatastoreRetry.Request(function()
                pages:AdvanceToNextPageAsync()
            end, { RequestType = Enum.DataStoreRequestType.GetSortedAsync, MaxRepeats = 3 })

            if not advanced then
                -- Serve the pages collected so far instead of failing the whole fetch
                break
            end

            pageCount += 1
            for _, entry in pages:GetCurrentPage() do
                table.insert(combined, entry)
            end
        end
    end

    return combined
end

return TournamentDatastore
