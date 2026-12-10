local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local DataStoreService = require(ServerStorage.Modules.CloudServices).DataStoreService

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

-- Save player leaderboards
local LEADERBOARD_UPDATE_TIMES = {} :: { [string]: number }
local UPDATE_INTERVAL = 60
-- Leaderboard autosave is the lowest-priority writer in the game: keep a real chunk of
-- the write budget free for player data and tournaments
local RESERVED_BUDGET = 10
local DRAIN_INTERVAL = 2
local LEADERBOARD_CONFIGS = Information.Leaderboards.Configs

local pendingUpdates = {}
local pendingIndex = {}
-- Last value queued per player+leaderboard: unchanged stats must not occupy drain slots
-- every interval
local lastQueuedValues = {} :: { [string]: number }

local function updateLeaderboard(leaderboardName: string, key: string, value: number)
    local dedupeKey = leaderboardName .. "|" .. key
    local existing = pendingIndex[dedupeKey]

    if existing then
        existing[3] = value
        return
    end

    local update = { leaderboardName, key, value }
    pendingIndex[dedupeKey] = update
    table.insert(pendingUpdates, update)
end

local function updatePlayerLeaderboard(player: Player, leaderboardName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:HasGameAccess() then
        return
    end
    if playerClass:IsInAFKChamber() then
        return
    end

    local config = LEADERBOARD_CONFIGS[leaderboardName]
    if not config or not next(config) then
        return
    end

    local replicaPath = config.ReplicaPath or { config.Stat }
    local newValue = playerClass:Get(replicaPath)
    if not newValue then
        return
    end

    local key = tostring(player.UserId)
    local dedupeKey = leaderboardName .. "|" .. key
    if lastQueuedValues[dedupeKey] == newValue then
        return
    end
    lastQueuedValues[dedupeKey] = newValue

    updateLeaderboard(leaderboardName, key, newValue)
end

Players.PlayerRemoving:Connect(function(player)
    local suffix = "|" .. tostring(player.UserId)
    for dedupeKey in lastQueuedValues do
        if string.sub(dedupeKey, -#suffix) == suffix then
            lastQueuedValues[dedupeKey] = nil
        end
    end
end)

local function updateLeaderboardForPlayers(leaderboardName: string, config)
    local interval = config.AutoSaveInterval
    if not interval then
        return
    end

    local now = os.clock()
    local lastUpdate = LEADERBOARD_UPDATE_TIMES[leaderboardName]

    if lastUpdate and now - lastUpdate < interval then
        return
    end
    LEADERBOARD_UPDATE_TIMES[leaderboardName] = now

    for _, player in Players:GetPlayers() do
        task.spawn(updatePlayerLeaderboard, player, leaderboardName)
    end
end

task.spawn(function()
    while true do
        local update = table.remove(pendingUpdates, 1)

        if not update then
            task.wait(1)
            continue
        end

        -- Keep RESERVED_BUDGET write units free for higher-priority writers
        while
            DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= RESERVED_BUDGET
        do
            task.wait(1 + math.random())
        end

        local name, key, value = table.unpack(update)
        local dedupeKey = name .. "|" .. key
        pendingIndex[dedupeKey] = nil

        -- The actual UpdateAsync inside LeaderboardClass.Update is budget-waited, gated
        -- and exponentially backed off via Utils:RetryDatastoreRequest
        Nodes.LEADERBOARD_UPDATE:FireSelf(name, key, value)

        -- Lazy drain with jitter: leaderboards have no freshness requirement
        task.wait(DRAIN_INTERVAL + math.random())
    end
end)

task.spawn(function()
    -- Jitter the scan so servers don't sweep their players in lockstep
    while task.wait(UPDATE_INTERVAL + math.random() * 15) do
        for leaderboardName, config in LEADERBOARD_CONFIGS do
            updateLeaderboardForPlayers(leaderboardName, config)
        end
    end
end)
