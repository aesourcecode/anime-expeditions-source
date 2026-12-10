local Category = {}

Category.CategoryInfo = {
    DisplayName = "Bingo Event",
    RequiredEvent = "BingoEvent",
    HideFromMenu = true,

    DataRequired = true
}
Category.QuestParameters = {
    Goals = { 1, 3, 5, 10 },
    Rewards = {
        { { Asset = "EventCoin", Amount = 50 }, { Asset = "Sparkle", Data = { Shiny = false } } },
        { { Asset = "EventCoin", Amount = 100 } },
        { { Asset = "EventCoin", Amount = 200 } },
        { { Asset = "Sparkle", Data = { Shiny = true } } }
    }
}

Category.Quests = {}

for index, goal in Category.QuestParameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest_{index}`] = {
        DisplayName = `Clear Board #{index}`,
        Rewards = Category.QuestParameters.Rewards[index],
        LayoutOrder = index,

        Objectives = {
            CompleteBingoBoard = {
                Type = "CompleteBingoBoard",
                Description = `Complete the Bingo board {goal} time{suffix}!`,
                Goal = goal
            }
        }
    }
end

return Category
