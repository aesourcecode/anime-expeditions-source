local Category = {}

Category.CategoryInfo = {
    DisplayName = "Golden Hour",
    RequiredEvent = "GoldenHourEvent",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    Goals = { 1, 5, 10 },
    Rewards = {
        -- { { Asset = "EventCoin", Amount = 20} },
        { { Asset = "EventCoin", Amount = 20 } },
        { { Asset = "EventCoin", Amount = 50 } },
        { { Asset = "EventCoin", Amount = 100 } }
    }
}
for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest{index}`] = {
        LayoutOrder = index,
        DisplayName = `Golden Hour #{index}`,
        Description = `Defeat Golden Hour stages {goal} times!`,
        Rewards = Parameters.Rewards[index],

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = `Defeat a Golden Hour stage`,
                Goal = goal,

                Conditions = {
                    { CheckType = "Equals", Value = script.Name, ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
                }
            }
        }
    }
end

return Category
