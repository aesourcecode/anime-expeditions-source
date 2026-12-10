local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

const AVAILABLE_GAMEMODES = { "Story", "Infinite", "Challenge", "Mastery", "Raid", "Portal", "BossRush" }
local formattedGamemodeList = {}

for _, gamemode in AVAILABLE_GAMEMODES do
    table.insert(formattedGamemodeList, `${gamemode}`)
end

local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Progress",
    ProgressText = "Today's Defeated Bosses:",

    LootboxAsset = nil,
    BossRewards = {
        { Asset = "TraitReroll", Amount = 1 }
    },
    BossRotationInterval = 60 * 30,
    ClearLimitInterval = 60 * 60 * 24,
    ClearLimit = 15,

    AvailableGamemodes = AVAILABLE_GAMEMODES,
    PossibleBosses = { "Titan Worm (Boss)" },
    Milestones = {},

    -- Styling
    DisplayName = "Boss Hunt",
    Frame = "Outlined",
    Layout = script.Name,
    Content = "Default",
    Background = "Default",

    Descriptions = {
        [1] = {
            Text = "Dangerous bosses have begun appearing across non-competitive stages, turning ordinary runs into sudden hunts for extra rewards."
        },
        [2] = {
            Text = "Defeat these roaming bosses to earn chests, build progress toward milestone rewards, and claim as many clears as you can before reaching the daily limit."
        },
        [3] = {
            Text = `Available Gamemodes:\n{table.concat(formattedGamemodeList, ", ")}`
        }
    },

    Schedule = {},
    FeaturedAsset = { Asset = "Senku" },
    MapName = "FlamingMonastery",
    Gradient = Colors.Gradients.BrightYellow,
    Label = "Loot Event",
    HideQuests = true,
    LayoutOrder = -100 + 1
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetMaxProgress(): number
    return self.ClearLimit
end

function Event:GetProgress(playerData: {}?): number
    local trackCounter = playerData and playerData.TrackCounter
    local counterData = trackCounter and trackCounter[self.DataKey] or {}
    local expiresAt = counterData.ExpiresAt or 0
    local now = workspace:GetServerTimeNow()

    if now > expiresAt then
        return 0
    end
    return counterData and counterData.Count or 0
end

function Event:GetCurrentBoss()
    local bosses = self.PossibleBosses
    local currentTime = workspace:GetServerTimeNow()
    local seed = math.floor(currentTime / Event.BossRotationInterval)
    local random = Random.new(seed)
    return bosses[random:NextInteger(1, #bosses)]
end

function Event:GetRewardPreview(playerData: {}?): {}
    local lootboxAsset = self.LootboxAsset
    return { { Asset = lootboxAsset } }
end

return Event
