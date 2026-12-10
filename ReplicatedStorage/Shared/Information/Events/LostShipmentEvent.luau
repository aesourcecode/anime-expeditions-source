local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    RewardPreview = { { Asset = "EventCoin" } },

    QuestCategories = { script.Name, `{script.Name}Milestones` },

    CrateAmountPer = 3,
    CrateInterval = 2 * 60 * 60,

    SpawnInterval = 2 * 60 * 60, -- Cycle time
    DespawnInterval = 1.99 * 60 * 60, -- Present for this duration of the SpawnInterval cycle

    -- Styling
    DisplayName = "Lost Shipment",
    Descriptions = {
        [1] = {
            Text = "A shipment has gone missing! Crates and cargo have begun appearing across the lobby, waiting for players to track them down and loot their contents for various treasures.",
            Item = "LostShipmentReward"
        }
    },

    Schedule = {},

    MapName = "WestCity",
    Unit = "TrunksEVO",
    Gradient = Colors.Gradients.Shenron,
    Label = "Reward Event",
    LayoutOrder = 7
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetProgress(playerData: {}?): number
    local trackCounter = playerData and playerData.TrackCounter
    local counterData = trackCounter and trackCounter[self.DataKey] or {}
    return counterData.Count or 0
end

function Event:GetMaxProgress(playerData: {}?): number
    return self.CrateAmountPer
end

return Event
