local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",

    QuestCategories = { script.Name },

    QueueData = {
        EventId = script.Name,
        MapName = "WestCity",
        Gamemode = "Event",
        TrialUnit = "Ballin"
    },

    -- Styling
    DisplayName = "Ballin' Trials",
    Frame = "Ink",
    Layout = script.Name,
    Content = script.Name,
    Background = "ShenronEvent",
    Descriptions = {
        [1] = {
            Text = "The court is calling! Step into a limited-time Trial where familiar warriors trade the battlefield for the hardwood, showing off their new Ballin’ style while you fight your way through a basketball-themed showdown."
        }
    },

    Schedule = {
        {
            StartUpdate = 1,
            EndUpdate = 2
        }
    },

    MapName = "WestCity",

    Gradient = Colors.Gradients.BrightYellow,
    Label = "Trial Event",
    LayoutOrder = 7
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
