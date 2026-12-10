local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",

    QuestCategories = { script.Name },
    BattlepassKey = script.Name,
    ShopKey = "SummerShop",

    DisabledGamemodes = {
        Tournament = true,
        TowerOfGod = true,
        TowerOfGod_Traitless = true,
        Trial = true,
        Lobby = true,
        Sandbox = true,
        Event = true
    },

    -- Styling
    DisplayName = "Summer Fish Fest",
    Frame = "Ink",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,
    Descriptions = {
        [1] = {
            Text = "Fish at designated locations throughout the Summer event to earn $SummerCurrency.",
            Item = "Fish15"
        },
        [2] = {
            Text = "Caught fish are automatically exchanged for $SummerCurrency after being reeled in.",
            Item = "SummerCurrency"
        },
        [3] = {
            Text = "Every catch rolls a unique type, weight, and quality, which determines its value."
        }
    },

    Schedule = {
        {
            StartUpdate = 2,
            EndUpdate = 4
        }
    },

    Gradient = Colors.Gradients.SummerYellowBlue,
    Label = "Fishing Event",
    MapName = "Summer2026Event",

    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
