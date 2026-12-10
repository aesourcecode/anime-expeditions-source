local Category = {}

Category.CategoryInfo = {
    DisplayName = "Boss Bounty",
    RequiredEvent = "BossBountyEvent",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    [1] = {
        Difficulty = "Normal",
        Goals = { 2, 4, 6 },
        Rewards = {
            { { Asset = "EventCoin", Amount = 20 } },
            { { Asset = "EventCoin", Amount = 50 } },
            { { Asset = "EventCoin", Amount = 100 } }
        }
    },
    [2] = {
        Difficulty = "Hard",
        Goals = { 2, 4, 6 },
        Rewards = {
            { { Asset = "EventCoin", Amount = 20 } },
            { { Asset = "EventCoin", Amount = 50 } },
            { { Asset = "EventCoin", Amount = 100 } }
        }
    }
}
for typeIndex, typeParameters in Parameters do
    for index, goal in typeParameters.Goals do
        local suffix = if goal == 1 then "" else "s"
        local difficulty = typeParameters.Difficulty

        Category.Quests[`Quest{difficulty}_{index}`] = {
            DisplayName = `{difficulty} Mode #{index}`,
            Rewards = typeParameters.Rewards[index],
            LayoutOrder = typeIndex * 10 + index,

            Objectives = {
                FinishGuessUnit = {
                    Type = "FinishGuessUnit",
                    Description = `Complete {difficulty} mode $Goal time{suffix}`,
                    Goal = goal,

                    Conditions = {
                        { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                        { CheckType = "Equals", ValueName = "Difficulty", Value = difficulty }
                    }
                }
            }
        }
    end
end

return Category
