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
            Text = "Go to Evolve",
            Action = "TeleportToArea",
            Arguments = { "Evolve" }
        }
    },

    -- Styling
    DisplayName = "Forge Fever",
    Descriptions = {
        [1] = {
            Text = "The forges roar white-hot as hammers crash against metal, flooding the battlefield with blazing potential."
        },
        [2] = {
            Text = "During this time, each evolution strikes deeper than ever before—greatly boosting your units’ Stat Potentials—and also counts toward special event quests that award extra rewards for evolving.",
            Item = "SpriteRainbow"
        }
    },
    Effects = {
        [1] = {
            Text = "Evolving a unit increases each Stat Potential (Damage, Range, SPA) by 2 grades instead of 1 (for example, S → SSS instead of S → SS)."
        }
    },

    Schedule = {
        {
            StartTime = os.time() + (6 * 24 * 60 * 60),
            EndTime = os.time() + (10 * 24 * 60 * 60)
        }
    },

    MapName = "Dressrosa",
    Unit = "DianeEVO",
    ModelRotation = 0.75,
    Gradient = Colors.Gradients.FireGradient,
    Label = "Boost Event",
    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
