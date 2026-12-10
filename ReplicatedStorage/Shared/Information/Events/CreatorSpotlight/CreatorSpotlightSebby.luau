local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Remaining",
    QuestCategories = { script.Name },
    Layout = script.Name,
    Frame = "Arcade",
    ShopKey = "EventCoin",
    -- Actions = { [1] = { Text = "Event Stage", Action = "TeleportArea", Arguments =
    -- {"Summon"}, }, },

    -- Creator Info
    UserId = 2770647486, -- Sebby
    -- CreatorName = "Cadaful",

    QueueData = {
        EventId = script.Name,
        MapName = "Dressrosa",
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

    HotbarInfo = {
        [1] = {
            Asset = "Luffy"
        }
    },

    MapName = "Dressrosa",
    ModelRotation = 0.25,
    Gradient = Colors.Gradients.Legendary,
    Label = "Update Event",
    LayoutOrder = 20
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
