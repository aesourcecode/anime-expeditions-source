local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },

    ShopKey = "EventCoin",
    Actions = {
        [1] = {
            Text = "Summon Units",
            Action = "TeleportToArea",
            Arguments = { "Summon" }
        }
    },

    -- Config
    Boosts = {
        GameShinyChanceBoost = 100,
        BannerShinyChanceBoost = 100
    },

    -- Styling
    DisplayName = "Shiny Overflow",
    Background = "ElementalWeather",

    Descriptions = {
        [1] = {
            Text = "A radiant glow sweeps across the world, making rare Shiny units appear more often throughout the event. Keep an eye out, for you may discover a dazzling new addition to your collection!",
            Item = "ShinyHunterGamepass"
        }
    },
    Effects = {
        [1] = {
            Text = "Shiny luck is boosted, increasing the odds of shiny Mythic rarity or higher units! Summoning shiny units during the event grants extra rewards based on how many times you obtain them."
        }
    },

    Schedule = {},

    MapName = "FlowerForest",
    FeaturedAsset = {
        Asset = "ZerefEVO",
        Shiny = true
    },

    Gradient = Colors.Gradients.Exclusive,
    Label = "Boost Event",
    Icon = "rbxassetid://80126530873906",
    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
