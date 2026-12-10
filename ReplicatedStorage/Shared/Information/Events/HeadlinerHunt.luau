local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },
    ClaimAllAllowed = true,
    ShopKey = "EventCoin",

    -- Styling
    DisplayName = "Headliner Hunt",
    Frame = "Outlined",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    -- Descriptions = { [1] = { Text = "A new chapter begins as freshly released units
    -- take center stage, their power surging for those who welcome them early and hone
    -- them into their next form during the update’s opening days.", Item = "EventCoin",
    -- }, }, Effects = { [1] = { Text = "Special quests reward you for obtaining units
    -- introduced in the current update.", }, [2] = { Text = "Evolving those featured
    -- update units during the event grants extra bonus rewards.", }, },

    Permanent = true,
    Schedule = {
        {
            StartUpdate = 0,
            EndUpdate = 1
        }
    },

    MapName = "FlowerForest",
    Unit = "KenpachiEVO",
    Gradient = Colors.Gradients.Secret,
    Label = "Update Event",
    LayoutOrder = 13
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
