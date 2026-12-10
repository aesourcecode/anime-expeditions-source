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
    RarityMultipliers = {
        Mythic = 1.25
    },

    -- Styling
    DisplayName = "Banner Blitz",
    Descriptions = {
        [1] = {
            Text = "Luck surges through the summoning halls as radiant sigils flare to life, blessing every pull with heightened fortune and showering those who keep summoning with extra limited-time rewards.",
            Item = "Gem"
        }
    },
    Effects = {
        [1] = {
            Text = "Banner luck is boosted, increasing the odds of Mythic rarity units! Summoning during the event grants extra rewards based on how many times you summon."
        }
    },

    Schedule = {},

    MapName = "SpiritCity",
    Unit = "MegumiEVO",
    Gradient = Colors.Gradients.BrightBlue,
    Label = "Boost Event",
    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
