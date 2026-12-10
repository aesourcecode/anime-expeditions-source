local Category = {}

Category.CategoryInfo = {
    DisplayName = "Creator Spotlight",
    RequiredEvent = "CreatorSpotlight",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- 5.0 Duckiez: tiers track the total ducks found (saved in
-- EventData.CreatorSpotlight.Duckiez).
local Parameters = {
    Goals = { 15, 30, 45, 60 },
    Rewards = {
        { { Asset = "EventCoin", Amount = 25 } },
        { { Asset = "EventCoin", Amount = 50 } },
        { { Asset = "EventCoin", Amount = 75 } },
        { { Asset = "EventCoin", Amount = 100 }, { Asset = "RuberDuckiezBanner", Amount = 1 } }
    }
}
for index, goal in Parameters.Goals do
    Category.Quests[`Duckiez{index}`] = {
        LayoutOrder = index,
        DisplayName = `Duck Hunt #{index}`,
        Description = `Find {goal} hidden rubber duckies.`,
        Rewards = Parameters.Rewards[index],

        Objectives = {
            CollectDuckiez = {
                Type = "CollectDuckiez",
                Description = `Find {goal} hidden rubber duckies.`,
                Goal = goal,
                CountMode = "MaxValue",
                ValueField = "Total",
                Conditions = {}
            }
        }
    }
end

return Category
