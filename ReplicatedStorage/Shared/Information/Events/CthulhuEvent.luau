local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)
local StageDropsModule = script.Parent.Parent:WaitForChild("StageDrops")

local Event = {
    DataKey = script.Name,
    Version = 1,

    QuestCategories = { script.Name },

    -- on every SpawnInterval seconds, allow fighting cthulhu
    SpawnInterval = 60 * 60,
    DespawnInterval = 10 * 60,

    QueueData = {
        Gamemode = "CthulhuEvent",
        MapName = "CthulhuEvent", -- lobby map from AssetList/Lobby
        Difficulty = "Hard",
        MaxPlayers = 4
    },

    DisplayName = "The Ancient One",
    Frame = "Ink",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,
    Descriptions = {
        [1] = { Text = "Every hour, the Ancient One rises" }
    },

    Schedule = {
        { StartUpdate = 3.5, EndUpdate = 6 }
    },

    MapName = "CthulhuEvent",
    Gradient = Colors.Gradients.Cthulhu or require(FusionPackage.Colors.Gradients.Cthulhu),
    Label = "World Boss",

    LayoutOrder = 5
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:IsPlayWindowOpen(now: number?): boolean
    now = now or os.time()
    local elapsed = now % self.SpawnInterval
    return elapsed < self.DespawnInterval
end

function Event:GetPlayWindowStart(now: number?): number
    now = now or os.time()
    return now - now % self.SpawnInterval
end

function Event:GetWinCounterKey(): string
    return self.DataKey .. "/Wins"
end

function Event:HasWonWindow(playerData: {}?, windowStart: number?): boolean
    windowStart = windowStart or self:GetPlayWindowStart()
    local eventData = playerData and playerData.EventData
    local cthulhuData = eventData and eventData[self.DataKey]
    local lastWinWindow = cthulhuData and cthulhuData.LastWinWindow
    if lastWinWindow and lastWinWindow >= windowStart then
        return true
    end

    -- Keep wins saved by the previous counter-based implementation.
    local trackers = playerData and playerData.TrackCounter
    local winCounter = trackers and trackers[self:GetWinCounterKey()]
    return winCounter ~= nil and (winCounter.Count or 0) >= 1 and (winCounter.ExpiresAt or 0) > windowStart
end

function Event:GetNextWindowTime(now: number?): number
    now = now or os.time()
    local elapsed = now % self.SpawnInterval
    if elapsed < self.DespawnInterval then
        local currentWindowStart = now - elapsed
        return currentWindowStart
    end
    return now - elapsed + self.SpawnInterval
end

function Event:GetRewardPreview(playerData: {}?): {}
    local StageDrops = require(StageDropsModule)
    local stageDrops = StageDrops:GetDisplayedDrops(self.QueueData, { PreviewWaveDrops = true })
    local rewards = table.clone(BaseEvent.GetRewardPreview(self, playerData) or {})
    local seen = {}
    for _, reward in rewards do
        seen[reward.Asset] = true
    end
    for _, reward in stageDrops do
        if not seen[reward.Asset] then
            table.insert(rewards, table.clone(reward))
            seen[reward.Asset] = true
        end
    end
    return rewards
end

return Event
