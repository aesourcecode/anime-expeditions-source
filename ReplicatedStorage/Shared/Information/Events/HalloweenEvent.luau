local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event: { [string]: any } = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name, `{script.Name}_Daily`, "HalloweenDoors" },
    ShopKey = "Halloween",
    BattlepassKey = script.Name,

    QueueData = {
        Gamemode = "SoulFurnace",
        MapName = "SoulFurnace",
        Difficulty = "Hard"
    },

    -- Styling
    DisplayName = "Halloween Event", -- Temporary. The event page title, prompts and Soul Furnace's access message all read this.
    Frame = "Halloween",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    Descriptions = {
        [1] = {
            Text = "Feed the Soul Furnace! Hold back endless waves, collect souls to forge power-ups and earn Candy Corn for the Halloween Shop."
        },
        [2] = {
            Text = "Ethereal doors appear along the lobby walls. Open one for a Trick or a Treat!"
        }
    },

    Schedule = {
        {
            StartUpdate = 5,
            EndUpdate = 6
        }
    },

    Gradient = Colors.Gradients.HalloweenTrick,
    Label = "Major Event",
    MapName = "SoulFurnace",
    HideQuests = true,
    Featured = true,
    LayoutOrder = -6
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
