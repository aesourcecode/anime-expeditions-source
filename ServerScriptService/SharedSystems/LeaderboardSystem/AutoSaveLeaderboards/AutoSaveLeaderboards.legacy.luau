local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)

-- Looks like LB class already cache values, so this is not needed :)

-- Save player leaderboards
local CACHED_LEADERBOARD_VALUES = {} :: { [string]: { [string]: number } }
local LEADERBOARD_UPDATE_TIMES = {} :: { [string]: number }
local UPDATE_INTERVAL = 10 -- Update interval NOT auto save interval
local LEADERBOARD_CONFIGS = Information.Leaderboards.Configs

local function getCachedValue(player: Player, leaderboardName: string): number?
    local leaderboard = CACHED_LEADERBOARD_VALUES[leaderboardName]
    local playerId = tostring(player.UserId)
    return leaderboard and leaderboard[playerId]
end

local function saveCachedValue(player: Player, leaderboardName: string, value: number)
    local leaderboard = CACHED_LEADERBOARD_VALUES[leaderboardName]
    local playerId = tostring(player.UserId)

    if not leaderboard then
        leaderboard = {}
        CACHED_LEADERBOARD_VALUES[leaderboardName] = leaderboard
    end
    leaderboard[playerId] = value
end

local function clearCachedValues(player: Player)
    local playerId = tostring(player.UserId)
    for _, leaderboard in CACHED_LEADERBOARD_VALUES do
        leaderboard[playerId] = nil
    end
end

local function updateLeaderboard(leaderboardName: string, key: string, value: number)
    Nodes.LEADERBOARD_UPDATE:FireSelf(leaderboardName, key, value)
end

local function updatePlayerLeaderboard(player: Player, leaderboardName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local config = LEADERBOARD_CONFIGS[leaderboardName]
    if not config or not next(config) then
        return
    end

    local replicaPath = config.ReplicaPath or { config.Stat }
    local newValue = ReplicaUtils:Get(playerClass.Replica, replicaPath)
    if not newValue then
        return
    end
    if getCachedValue(player, leaderboardName) == newValue then
        return
    end

    local key = tostring(player.UserId)
    updateLeaderboard(leaderboardName, player.UserId, newValue)
    saveCachedValue(player, leaderboardName, newValue)
    print("Updated", leaderboardName, player, newValue)
end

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

Players.PlayerRemoving:Connect(clearCachedValues)

task.spawn(function()
    while task.wait(UPDATE_INTERVAL) do
        for leaderboardName, config in LEADERBOARD_CONFIGS do
            updateLeaderboardForPlayers(leaderboardName, config)
        end
    end
end)
