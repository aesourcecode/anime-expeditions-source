local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Signal = require("@packages/ReplicaShared").Signal
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)

local Config = require(ReplicatedStorage.Shared.Information.Config)
local ExternalStoreService = require(ServerStorage.Modules.ExternalStoreService)
local GuildService = require(ServerScriptService.SharedSystems.GuildSystem.GuildService)
local LeaderboardClass = require(script.LeaderboardClass)

local Leaderboards: { [string]: LeaderboardClass.Class } = {}
local Routes = Information.Leaderboards.Configs
local Cache = {}
local Cache_Duration = 60 * 3

local function getLeaderboard(leaderboardName: string): LeaderboardClass.Class?
    if Leaderboards[leaderboardName] then
        return Leaderboards[leaderboardName]
    end

    local config = Routes[leaderboardName]
    if not config then
        return nil
    end

    local leaderboard = LeaderboardClass.new(config)
    Leaderboards[leaderboardName] = leaderboard
    return leaderboard
end
Nodes.GET_LEADERBOARD_OBJ:IgnoreClient()
Nodes.GET_LEADERBOARD_OBJ:Connect(getLeaderboard)

local function updateLeaderboard(leaderboardName: string, key: string, value: number)
    local leaderboard = getLeaderboard(leaderboardName)
    if not leaderboard then
        return
    end
    task.defer(function()
        leaderboard:Update(key, value)
    end)
end

local function updateLeaderboardWithStat(stat: string, key: string, value: number)
    for leaderboardName, leaderboard in Leaderboards do
        if leaderboard.Stat == stat then
            task.defer(function()
                leaderboard:Update(key, value)
            end)
        end
    end
end

-- External Can reduce expire time if needed, for now we only need name, which doesnt
-- change often
local GuildInfoCache, GuildInfoCacheExpire = {}, 60 * 30
local function resolveGuildName(guildId: string)
    local cache = GuildInfoCache[guildId]
    if cache and (os.time() - cache.fetchedAt) < GuildInfoCacheExpire then
        return cache.value
    end

    local found, value = ExternalStoreService:Get(`guild:{guildId}`)
    if not found or not value then
        value = GuildService.GetPublicGuildData(guildId)
        if value then
            task.spawn(function()
                ExternalStoreService:Set(`guild:{guildId}`, value, { expire = 60 * 60 * 24 })
            end)
        end
    end

    if value then
        GuildInfoCache[guildId] = { value = value, fetchedAt = os.time() }
        return value
    end

    return nil
end

-- Adds guild info into entries
local function updateLeaderboardGuildEntries(entries: {})
    local toFetch = {}
    local now = os.time()

    for i = #entries, 1, -1 do
        local entry = entries[i]
        local cache = GuildInfoCache[entry.key]
        if cache and cache.value.LeaderboardEnabled == false then
            table.remove(entries, i)
            continue
        end

        if entry.name then
            continue
        end
        if not cache or (now - cache.fetchedAt) >= GuildInfoCacheExpire then
            table.insert(toFetch, entry.key)
        end
    end

    -- Only get guild info from external if needed (not in cache or past expiration)
    if #toFetch > 0 then
        local keys = table.create(#toFetch)
        for i, guildId in toFetch do
            keys[i] = `guild:{guildId}`
        end

        local t0 = os.clock()
        local found, values = ExternalStoreService:GetMany(keys)
        if found and values then
            for i, guildId in toFetch do
                local value = values[`guild:{guildId}`]
                if not value then
                    value = GuildService.GetPublicGuildData(guildId)
                    if value then
                        task.spawn(function()
                            ExternalStoreService:Set(`guild:{guildId}`, value, { expire = 60 * 60 * 24 })
                        end)
                    end
                end
                if value then
                    GuildInfoCache[guildId] = { value = value, fetchedAt = now }
                end
            end
        else
            for _, guildId in toFetch do
                resolveGuildName(guildId)
            end
        end

        -- warn(`[GuildLB] GetMany found={found} took={os.clock() - t0}s toFetch={#toFetch}`)
    end

    -- Apply from cache
    for _, entry in entries do
        if entry.name then
            continue
        end
        local cache = GuildInfoCache[entry.key]
        if cache then
            entry.name = cache.value.Name
            entry.image = cache.value.Image
            entry.level = cache.value.Level
        end
    end
end

local Pending = {}

local function filterAllowedEntries(entries: {})
    local filtered = {}

    for _, entry in entries do
        if entry.userId and not Information:IsUserAllowedToLeaderboard(entry.userId) then
            continue
        end

        table.insert(filtered, entry)
    end

    for i, entry in filtered do
        entry.rank = i
    end

    return filtered
end

local function getLeaderboardEntry(player: Player, leaderboardName: string, topN: number?, skipCache: boolean?)
    if string.find(leaderboardName, "Guild") and Config.Values.DisableGuild then
        return {}
    end

    local topN = topN or 100
    local leaderboard = getLeaderboard(leaderboardName)
    if not leaderboard then
        warn(`Unknown leaderboard {leaderboardName}`)
        return {}
    end

    local key = `{leaderboardName}:{tostring(topN)}`
    if not skipCache and Cache[key] and os.time() - Cache[key].Time < Cache_Duration then
        return filterAllowedEntries(Cache[key].Entries)
    end

    if Pending[key] then
        return filterAllowedEntries(Pending[key]:Wait())
    end

    local signal = Signal.New()
    Pending[key] = signal

    local entries = leaderboard:Get(topN)
    if string.find(leaderboardName, "Guild") then
        updateLeaderboardGuildEntries(entries)
    end

    Cache[key] = {
        Entries = entries,
        Time = os.time()
    }
    Pending[key] = nil
    signal:Fire(entries)
    return filterAllowedEntries(entries)
end

local function getLeaderboardEntryClient(player: Player, leaderboardName: string, topN: number?)
    return getLeaderboardEntry(player, leaderboardName, topN, false)
end

local function getLeaderboardKey(player: Player, leaderboardName: string, key: string?)
    key = tostring(key or player.UserId)
    local leaderboard = getLeaderboard(leaderboardName)
    if not leaderboard then
        return { rank = nil, value = nil }
    end
    return leaderboard:GetKey(key)
end

-- Server
Nodes.LEADERBOARD_UPDATE:IgnoreClient()
Nodes.LEADERBOARD_UPDATE:Connect(updateLeaderboard)

Nodes.LEADERBOARD_UPDATE_STAT:IgnoreClient()
Nodes.LEADERBOARD_UPDATE_STAT:Connect(updateLeaderboardWithStat)

Nodes.LEADERBOARD_GET_SERVER:IgnoreClient()
Nodes.LEADERBOARD_GET_SERVER:Connect(getLeaderboardEntry)

-- Server & Client
Nodes.LEADERBOARD_GET:HandleRequest(getLeaderboardEntryClient)
Nodes.LEADERBOARD_GET_KEY:HandleRequest(getLeaderboardKey)
