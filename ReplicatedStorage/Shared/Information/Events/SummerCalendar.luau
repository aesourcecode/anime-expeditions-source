local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))
local BaseEvent = require(script.Parent.CalendarBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    Calendar = "SummerCalendar",

    -- Styling
    DisplayName = "Summer Calendar",
    Frame = "Outlined",
    Layout = "Calendar",
    Content = "Calendar",
    Background = "Calendar",

    Descriptions = {
        [1] = {
            Text = "Log in each day during the week-long Summer Login Event to claim a new reward and make the most of the season!"
        }
    },

    Schedule = {
        {
            StartUpdate = 2,
            EndUpdate = 3
        }
    },

    BackgroundImage = Images.Thumbnails.Summer2026,
    -- Unit = "HinataEVO",
    Gradient = Colors.Gradients.SummerYellowBlue,
    Label = "Login Event",
    HideQuests = true,

    LayoutOrder = -5
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
