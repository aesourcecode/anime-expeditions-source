local Category = {}

Category.CategoryInfo = {
    DisplayName = "Forge Fever",
    RequiredEvent = "ForgeFever",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    Goals = { 1, 2, 3, 4, 5 },
    Rewards = {
        { { Asset = "EventCoin", Amount = 20 } },
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 60 } },
        { { Asset = "EventCoin", Amount = 80 } },
        { { Asset = "EventCoin", Amount = 100 } }
    }
}
for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest{index}`] = {
        DisplayName = `Evolve Reward #{index}`,
        Description = "Evolve $Goal units during Forge Fever to earn extra bonus rewards!",
        Rewards = Parameters.Rewards[index],

        Objectives = {
            EvolveUnit = {
                Type = "EvolveUnit",
                Description = `Evolve Goal unit{suffix}`,
                Goal = goal
            }
        }
    }
end

return Category
