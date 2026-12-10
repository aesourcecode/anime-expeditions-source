local ServerStorage = game:GetService("ServerStorage")
const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
local Utils = require(game.ReplicatedStorage.Shared.Utils)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local BaseTournament = {}
BaseTournament.__index = BaseTournament

-- GetDataKey is on every datastore code path; memoize the config lookups. Weak keys so
-- destroyed tournament params don't pin their cache.
local DATA_KEY_CACHE_TTL = 30
local DataKeyCache = setmetatable({}, { __mode = "k" })

function BaseTournament:GetDisplayName(): string
    return self.DisplayName
end

function BaseTournament:GetCurrentSeason(): number
    local now = os.time()
    local season = math.floor((now - self.StartTime) / self.Duration) + 1
    return season
end

function BaseTournament:GetSeasonEndTime(season: number?): number
    local currentSeason = season or self:GetCurrentSeason()
    return self.StartTime + (currentSeason * self.Duration)
end

function BaseTournament:IsSeasonEnded(season: number?): boolean
    local seasonEndTime = self:GetSeasonEndTime(season or self:GetCurrentSeason())
    return os.time() > seasonEndTime
end

function BaseTournament:GetPlayerTournamentData(player: Player, season: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    local tournamentData = playerClass:Get({ "TournamentData" })
    if not tournamentData then
        return nil
    end

    local querySeason = season or self:GetCurrentSeason()
    local seasonKey = tostring(querySeason)

    local active = tournamentData.ActiveBrackets and tournamentData.ActiveBrackets[self.Id]
    local activeEntry = active and active[seasonKey]

    local history = tournamentData.History and tournamentData.History[self.Id]
    local historyEntry = history and history[seasonKey]

    -- Prefer whichever entry actually has a TeamKey - a bracket-only reservation in
    -- ActiveBrackets (no TeamKey) should never shadow a real finalized entry that already
    -- migrated to History. This also covers tournaments whose currentSeason never
    -- advances (e.g. ManualTournament), where ActiveBrackets alone isn't reliably
    -- authoritative after migration.
    if activeEntry and activeEntry.TeamKey then
        return activeEntry
    end
    if historyEntry then
        return historyEntry
    end
    return activeEntry

    -- local currentSeason = self:GetCurrentSeason() if season and season ~= currentSeason
    -- then local history = tournamentData.History and tournamentData.History[self.Id]
    -- return history and history[tostring(season)] or nil end

    -- local active = tournamentData.ActiveBrackets and
    -- tournamentData.ActiveBrackets[self.Id] return active and
    -- active[tostring(currentSeason)] or nil
end

-- Return's key used for datastores & the season it was reset on.
function BaseTournament:GetDataKey(season: number?): (string, number)
    local s = season or self:GetCurrentSeason()

    local cache = DataKeyCache[self]
    local cached = cache and cache[s]
    if cached and os.clock() - cached.Time < DATA_KEY_CACHE_TTL then
        return cached.Key, cached.ResetSeason
    end

    local config = ConfigProvider.getConfigAsync()

    local globalData = config:GetValue("TournamentKey")
    local globalKey = typeof(globalData) == "table" and globalData.Key or globalData
    local globalResetSeason = (typeof(globalData) == "table") and globalData.ResetSeason or nil

    local ok, specific = pcall(function()
        return config:GetValue(`TournamentKey_{self.Id}_{s}`)
    end)

    local specificKey = ok and specific and (typeof(specific) == "table" and specific.Key or specific) or nil
    local specificResetSeason = (ok and specific and typeof(specific) == "table") and specific.ResetSeason or nil

    local key, resetSeason = globalKey, globalResetSeason
    if specificKey then
        key = `{globalKey}_{specificKey}`
        resetSeason = specificResetSeason or globalResetSeason
    end

    if not cache then
        cache = {}
        DataKeyCache[self] = cache
    end
    cache[s] = { Key = key, ResetSeason = resetSeason, Time = os.clock() }

    return key, resetSeason
end

-- Must be called when a TournamentKey config value changes so new datastore names are
-- picked up immediately instead of after the cache TTL.
function BaseTournament:ClearDataKeyCache()
    DataKeyCache[self] = nil
end

function BaseTournament:GetDataStoreName(season: number, bracketName: string, dataKey: string?): string
    local key = dataKey or self:GetDataKey(season)
    if typeof(key) == "table" then
        key = key.Key
    end

    return `{key}_{self.Id}_{season}_{bracketName}`
end

return BaseTournament
