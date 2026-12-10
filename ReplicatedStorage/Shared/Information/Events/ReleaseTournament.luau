local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",

    QuestCategories = { script.Name },
    RewardPreview = {
        { Asset = "Sugar" },
        { Asset = "Sugar", Data = { Shiny = true } },
        { Asset = "TraitReroll" },
        { Asset = "StatReroll" },
        { Asset = "StatLock" },
        { Asset = "Gem" }
    },

    Actions = {
        [1] = {
            Text = "View Tournament",
            Action = "ViewTournament",
            Arguments = { "Release" }
        }
    },

    -- Styling
    DisplayName = "Release Tournament",
    Frame = "SideGradient",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    Descriptions = {
        [1] = {
            Text = "The gates open on a world-first showdown as players race to the top of the launch leaderboards, with every contender earning a commemorative limited unit and only the fiercest competitors claiming the rarest spoils."
        }
    },

    Effects = {
        [1] = {
            Text = "All participating players receive a free limited unit as a participation reward!"
        }
    },

    Schedule = {},

    Unit = "Sugar",
    ModelRotation = -0.25,
    Gradient = Colors.Gradients.Yen,
    Label = "Limited Tournament",
    LayoutOrder = 5
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
