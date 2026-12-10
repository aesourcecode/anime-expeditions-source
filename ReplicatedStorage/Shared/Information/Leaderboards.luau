local Leaderboards = {}
local intervals = {}

local MaxTimeOffset = 60 * 10

Leaderboards.Configs = {
    ["GuildExp"] = {
        Stat = "GuildExp",
        External = true,
        ExternalTopN = 10
    },
    ["GuildGoldDonated"] = {
        Stat = "GuildGoldDonated"
    },

    ["PlayerLevel"] = {
        DisplayName = "Top Player Level",
        DisplayType = "Default",

        Stat = "Level",
        ReplicaPath = { "Level" },

        AutoSaveInterval = 60 * 15
    },
    ["PlayerPlaytime"] = {
        DisplayName = "Top Total Playtime",
        DisplayType = "Time",

        Stat = "TotalPlaytime",
        ReplicaPath = { "Stats", "TotalPlaytime" },

        AutoSaveInterval = 60 * 15
    },
    ["PlayerGemsSpent"] = {
        DisplayName = "Top Gems Spent",
        DisplayType = "Default",

        Stat = "GemsSpent",
        ReplicaPath = { "Stats", "GemsSpent" },

        AutoSaveInterval = 60 * 15
    },
    ["PlayerGamesWon"] = {
        DisplayName = "Top Games Won",
        DisplayType = "Default",

        Stat = "GamesWon",
        ReplicaPath = { "Stats", "GamesWon" },

        AutoSaveInterval = 60 * 15
    }
}

-- Adds an offset to leaderboards that would otherwise update at the same time, helping
-- reduce DataStore usage. I think it's a nice improvement, but if it's annoying, feel
-- free to remove it or set the offsets manually.
for leaderboardName, config in Leaderboards.Configs do
    if not config.AutoSaveInterval then
        continue
    end

    local key = tostring(config.AutoSaveInterval)

    if not intervals[key] then
        intervals[key] = {}
    end

    table.insert(intervals[key], leaderboardName)
end

for _, lbNames in intervals do
    local count = #lbNames

    for index, leaderboardName in lbNames do
        local config = Leaderboards.Configs[leaderboardName]
        if count > 1 then
            config.AutoSaveInterval += math.floor(((index - 1) / (count - 1)) * MaxTimeOffset)
        end
    end
end
table.clear(intervals)
return Leaderboards
