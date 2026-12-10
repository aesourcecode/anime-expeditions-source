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

    -- Config
    Multiplier = 15,
    DisabledGamemodes = {
        Tournament = true,
        TowerOfGod = true,
        TowerOfGod_Traitless = true,
        -- Infinite = true,
        Trial = true,
        Lobby = true,
        Sandbox = true
        -- Expedition = true,
    },

    -- Styling
    DisplayName = "Elemental Weather",
    Frame = "SideGradient",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    Descriptions = {
        [1] = {
            Text = "An elemental front sweeps across the world, bathing every battlefield in a single dominant power and leaving enemies unusually vulnerable to units who wield that favored element."
        }
    },
    Effects = {
        [1] = {
            Text = "All enemies in non-competitive gamemodes (Story, Mastery Stages, Raids, and Challenges) gain an additional 15% weakness to the event’s featured element!"
        }
    },

    Schedule = {
        {
            StartUpdate = 1,
            EndUpdate = 2
            -- StartTime = os.time() + (3 * 24 * 60 * 60), EndTime = os.time() + (7 * 24 *
            -- 60 * 60),
        }
    },

    MapName = "SpiritCity",
    Gradient = Colors.Gradients.Exclusive,
    Label = "Boost Event",
    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
