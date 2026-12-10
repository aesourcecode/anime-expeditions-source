local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },
    ClaimAllAllowed = true,
    HideFromMenu = true,

    -- Styling
    DisplayName = "Expedition Guide",
    Frame = "Outlined",
    Layout = "NewPlayerEvent",
    Content = "NewPlayerEvent",
    Background = "NewPlayerEvent",

    Descriptions = {
        [1] = {
            Text = "A permanent Expedition guide for new players, featuring beginner quests that introduce building, upgrading, and more!",
            Item = "ExpeditionCoin"
        }
    },

    Permanent = true,
    Schedule = {
        {
            StartUpdate = -2,
            EndUpdate = -1
        }
    },

    MapName = "SchoolGroundsExpedition",
    Unit = "Luffy",
    Gradient = Colors.Gradients.Cyan,
    Label = "Guide Questline",
    HideQuests = true,
    LayoutOrder = -100
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:ViewEvent()
    Nodes.TELEPORT_TO_NPC:FireServer(Event.DataKey)
end

return Event
