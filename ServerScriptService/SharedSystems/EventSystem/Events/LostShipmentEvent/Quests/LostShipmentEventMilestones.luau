local Category = {}

Category.CategoryInfo = {
    DisplayName = "Lost Shipment Milestones",
    RequiredEvent = "LostShipmentEvent",
    HideFromMenu = true,

    -- Repeatable = true,
    DataRequired = true
}

Category.Quests = {}

local milestoneParameters = {
    Goals = { 1, 5, 10 },

    -- Rewards based on index

    Rewards = {
        { Asset = "EventCoin", Amount = 25 },
        { Asset = "EventCoin", Amount = 50 },
        { Asset = "EventCoin", Amount = 100 }
    }
}

for index, goal in milestoneParameters.Goals do
    Category.Quests[`LostShipmentMilestone{index}`] = {
        DisplayName = "Lost Shipment Milestone",
        Description = `Collect {goal} shipment{goal > 1 and "s" or ""}!`,
        Layout = 1 + index,
        Rewards = { milestoneParameters.Rewards[index] },

        Objectives = {
            ReturnCrate = {
                Type = "ReturnCrate",
                Description = `Return {goal} shipment{goal > 1 and "s" or ""} to $Trunks`,
                Goal = goal,

                Conditions = {}
            }
        }
    }
end

return Category
