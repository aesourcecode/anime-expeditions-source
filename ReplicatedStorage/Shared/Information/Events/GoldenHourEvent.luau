local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Types = require(ReplicatedStorage.Shared.Types)
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",

    QuestCategories = { script.Name },

    BoostInterval = 60 * 30,
    LootTable = { -- Any entries without Chance, will be given.
        { Asset = "GoldenHourReward", Amount = 1 }
        -- { Asset = "TraitReroll", Amount = {3,6}, }, { Asset = "EquipmentReroll", Amount =
        -- {3,6}, }, { Asset = "EquipmentLock", Amount = {3,6}, }, { Asset = "Gem", Amount =
        -- {500,1500}, }, { Asset = "Gold", Amount = {2500,5000}, }, { Asset =
        -- "AOEColorGolden", Amount = 1, Chance = 5 },
    },

    -- Styling
    DisplayName = "Golden Hour",
    Background = "ElementalWeather",
    Descriptions = {
        [1] = {
            Text = "A golden light descends upon the world, transforming random stages into gleaming trials filled with great danger and greater treasure. Conquer these golden stages at heightened difficulty to earn bonus rewards!",
            Item = "GoldenHourReward"
        }
    },
    RewardPreview = {
        { Asset = "GoldenHourReward" }
    },

    Schedule = {},

    MapName = "EnelPortalMap",
    Unit = "Luffy",
    Gradient = Colors.Gradients.BrightYellow,
    Label = "Reward Event",
    LayoutOrder = 7
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetSeed(now: number?): number
    local now = now or os.time()
    local duration = self.BoostInterval
    return now - (now % duration)
end

function Event:GetBoostedMap(now: number?): string
    if RunService:IsRunning() then
        local Maps = require(ReplicatedStorage.Shared.Information.Maps)
        local seed = self:GetSeed(now)
        return Maps:GetRandomMap("Story", seed)
    end
    return "SchoolGrounds"
end

function Event:GetBoostedQueueData(now: number?): Types.QueueData
    local Maps = require(ReplicatedStorage.Shared.Information.Maps)
    local mapName = self:GetBoostedMap(now)
    local orderedActs = Maps:GetOrderedActs("Story", mapName)
    local actName = orderedActs[#orderedActs]

    return {
        Gamemode = script.Name,
        MapName = mapName,
        ActName = actName,
        Difficulty = "Hard"
    }
end

function Event:CanPlayerReceiveRewards(playerData: {}?, now: number?): boolean
    local currentSeed = self:GetSeed(now)
    local playerEventData = self:GetEventData(playerData) or {}
    local lastClaimedSeed = playerEventData.LastClaimedSeed
    return lastClaimedSeed ~= currentSeed
end

return Event
