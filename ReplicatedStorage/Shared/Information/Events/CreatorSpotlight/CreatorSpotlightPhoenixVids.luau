local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.Parent.QuestBase)

-- Archived 2026-10-28: PhoenixVids spotlight (4.x), replaced by Duckiez in 5.0.
local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Remaining",
    QuestCategories = { script.Name },
    Layout = "CreatorSpotlight",
    Background = "ShenronEvent",
    Frame = "Arcade",
    ShopKey = "EventCoin",

    -- Creator Info
    UserId = 1452397144, -- Phoenix
    CreatorName = "PhoenixVids",

    QueueData = {
        EventId = script.Name,
        MapName = "SchoolGrounds",
        Gamemode = "Event",
        Difficulty = "Hard"
    },

    -- Styling
    DisplayName = "Creator Spotlight",
    Descriptions = {
        [1] = {
            Text = "A featured creator steps into the limelight each update, shaping their own limited-time stage and filling it with challenges, secrets, and a cache of hand-picked rewards for those who clear it.",
            Item = "EventCoin"
        }
    },

    Schedule = {
        {
            StartUpdate = 0,
            EndUpdate = 1
        }
    },

    HotbarInfo = {},

    MapName = "SchoolGrounds",
    ModelRotation = 0.25,
    Gradient = Colors.Gradients.Pink,
    Label = "Update Event",
    LayoutOrder = 11
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
