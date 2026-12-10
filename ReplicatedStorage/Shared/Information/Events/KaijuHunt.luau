local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))
local BaseEvent = require(script.Parent.BaseBountyBoard)
local KaijuEvent = require(script.Parent.KaijuEvent)

-- One hunt per merged monster rarity in Monster Clash, the board resets every 6 hours
-- (see the KaijuHunt quest category)
local Event = table.clone(BaseEvent)
Event.DataKey = script.Name
Event.QuestCategories = { script.Name }
Event.ProgressText = "Hunts Left"

-- Styling
Event.DisplayName = "Monster Hunt"
Event.Background = "KaijuEvent"
Event.Descriptions = {
    [1] = {
        Text = "A new board of hunts appears every 6 hours, one for each merged monster rarity in Monster Clash. Rarer monsters pay out more event currency!"
    }
}

-- Runs alongside the Kaiju event
Event.Schedule = KaijuEvent.Schedule

Event.MapName = "KaijuEvent"
Event.Gradient = Colors.Gradients.Kaiju
Event.Label = "Hunt Event"
Event.LayoutOrder = KaijuEvent.LayoutOrder + 1

return Event
