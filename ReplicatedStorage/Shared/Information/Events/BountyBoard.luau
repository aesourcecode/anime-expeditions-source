local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))
local BaseEvent = require(script.Parent.BaseBountyBoard)

local Event = table.clone(BaseEvent)
Event.DataKey = script.Name
Event.QuestCategories = { script.Name }
Event.RerollCost = 1000

-- Styling
Event.DisplayName = "Bounty Board"
Event.Background = "ElementalWeather"
Event.Descriptions = {
    [1] = {
        Text = "A new set of bounties appears on your board each day, with rarer contracts offering tougher objectives and better rewards. Spend Gold to reroll a bounty’s rarity and objectives!"
    }
}

Event.Schedule = {
    {
        StartUpdate = 0.5,
        EndUpdate = 1
    }
}

Event.MapName = "SchoolGrounds"
Event.Gradient = Colors.Gradients.GeoBrown
Event.LayoutOrder = -100 + 2

-- function Event:IsBannerVisible(playerData: {}?) return false end

return Event
