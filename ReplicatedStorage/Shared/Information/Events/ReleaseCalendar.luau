local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))
local BaseEvent = require(script.Parent.CalendarBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    Calendar = "ReleaseCalendar",

    -- Styling
    DisplayName = "Release Calendar",
    Frame = "Outlined",
    Layout = "Calendar",
    Content = "Calendar",
    Background = "Calendar",

    Descriptions = {
        [1] = {
            Text = "Wow this is a cool login event with so many free rewards! This is awesome!"
        }
    },

    Schedule = {
        {
            StartUpdate = 0,
            EndUpdate = 1
        }
    },

    BackgroundImage = Images.Thumbnails.Frieren,
    Unit = "HinataEVO",
    Gradient = Colors.Gradients.Yen,
    Label = "Login Event",
    HideQuests = true,
    LayoutOrder = -5
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
