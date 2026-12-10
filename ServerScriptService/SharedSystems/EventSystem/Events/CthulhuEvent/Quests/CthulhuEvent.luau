local Category = {}

Category.CategoryInfo = {
    DisplayName = "The Ancient One",
    RequiredEvent = "CthulhuEvent",
    HideFromMenu = true,
    DataRequired = true,
    Repeatable = false
}

Category.Quests = {}

local Parameters = {
    Goals = { 1, 5, 10 },
    Rewards = {
        { { Asset = "EventCoin", Amount = 20 } },
        { { Asset = "EventCoin", Amount = 50 } },
        { { Asset = "EventCoin", Amount = 100 } }
    }
}

for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest{index}`] = {
        DisplayName = `The Ancient One #{index}`,
        LayoutOrder = index,
        Rewards = Parameters.Rewards[index],

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = `Clear The Ancient One stage $Goal time{suffix}`,
                Goal = goal,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "CthulhuEvent" },
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true }
                }
            }
        }
    }
end

return Category
