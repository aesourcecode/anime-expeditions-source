local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.Base)

local Event = {
    DataKey = script.Name,
    Version = 1,

    MaxProgress = 5,
    ProgressDisplay = "Remaining",
    RemainingText = "Remaining Count:",

    Actions = {
        [1] = {
            Text = "Go to Event",
            Action = "TeleportArea",
            Arguments = { "Evolution" }
        }
    },

    -- Styling
    DisplayName = "Test Event",
    Descriptions = {
        [1] = {
            Text = "The forges roar white-hot as hammers crash against metal, flooding the battlefield with blazing potential.",
            Item = "Gem"
        },
        [2] = {
            Text = "During this time, each evolution strikes deeper than ever before—greatly boosting your units’ Stat Potentials—and also counts toward special event quests that award extra rewards for evolving."
        }
    },

    Schedule = {
        {
            StartTime = os.time() - 5,
            EndTime = os.time() + 5
        }
    },

    MapName = "FlowerForest",
    Unit = "Hinata",
    Gradient = Colors.Gradients.Green,
    Label = "Limited Event",
    LayoutOrder = 1
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event

--[[
Example Parameters:

]]
