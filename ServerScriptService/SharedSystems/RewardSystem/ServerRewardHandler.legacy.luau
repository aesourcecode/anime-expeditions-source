local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local _RNG = Random.new()

-- e.g rewards = { {Asset = "Hinata", Amount = 1, Chance = 12, Data = {Shiny = true}},
-- {Asset = "Gem", Amount = 100} } Nodes.GRANT_REWARDS:FireSelf(player, rewards)

local function grantReward(
    player: Player,
    entry: Types.RewardEntry,
    stageInfo: {}?,
    source: Types.RewardSource?
): ({ string }, { Types.AssetData })
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:TryRewardEntry(entry, stageInfo, source)
end

local function grantRewards(
    player: Player,
    entries: { Types.RewardEntry },
    stageInfo: {}?,
    source: Types.RewardSource?
): { Types.RewardEntry }
    assert(typeof(entries) == "table", "grantRewards: entries must be a table")

    local dataEntries = {}
    for _, entry in entries do
        local success, result, addedEntries = pcall(grantReward, player, entry, stageInfo, source)
        if success then
            TableUtils.MutExtend(dataEntries, addedEntries)
        else
            warn(result)
        end
    end
    return dataEntries
end

Nodes.GRANT_REWARD:IgnoreClient()
Nodes.GRANT_REWARD:Connect(function(
    player: Player,
    entry: Types.RewardEntry,
    stageInfo: {}?,
    source: Types.RewardSource?
)
    return grantReward(player, entry, stageInfo, source)
end)

Nodes.GRANT_REWARDS:IgnoreClient()
Nodes.GRANT_REWARDS:Connect(function(
    player: Player,
    entries: { Types.RewardEntry },
    stageInfo: {}?,
    source: Types.RewardSource?
)
    return grantRewards(player, entries, stageInfo, source)
end)
