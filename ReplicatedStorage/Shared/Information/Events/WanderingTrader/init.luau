local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,
    Permanent = true,

    -- Schedule, stock pools and prices live in the "Wandering Trader" sheet tab
    -- (fallbacks in script.Tuning).

    -- Styling
    DisplayName = "Wandering Trader",
    Descriptions = {
        [1] = {
            Text = "Every Sunday a mysterious trader rolls into the lobby for 24 hours, selling units and items you can no longer get anywhere else in exchange for gems.",
            Item = "Gem"
        }
    },
    Effects = {
        [1] = {
            Text = "Every player gets their own stock. Units come as shards: collect enough to get the evolved unit."
        },
        [2] = {
            Text = "Stock doesn't restock until the trader returns next week."
        }
    },

    Schedule = {},

    MapName = "SchoolGrounds",
    Unit = "Senku",
    Gradient = Colors.Gradients.Green,
    Label = "Limited Event",
    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
