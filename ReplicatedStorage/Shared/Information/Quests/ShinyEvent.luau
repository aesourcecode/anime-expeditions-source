local Category = {}

Category.CategoryInfo = {
    DisplayName = "Shiny Overflow",
    RequiredEvent = "ShinyEvent",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    [1] = {
        Goals = { 5, 10, 20 },
        Rewards = {
            { { Asset = "EventCoin", Amount = 20 } },
            { { Asset = "EventCoin", Amount = 50 } },
            { { Asset = "EventCoin", Amount = 100 } }
        }
    },
    [2] = {
        Rarity = "Mythic",
        Goals = { 1, 3 },
        Rewards = {
            { { Asset = "EventCoin", Amount = 100 } },
            { { Asset = "EventCoin", Amount = 200 } }
        }
    }
}
for typeIndex, typeParameters in Parameters do
    for index, goal in typeParameters.Goals do
        local suffix = if goal == 1 then "" else "s"
        local rarity = typeParameters.Rarity
        local rarityText = if rarity then ` {rarity}` else ""
        local titleRarity = if rarity then `{rarity} ` else ""

        Category.Quests[`Quest{typeIndex}_{index}`] = {
            DisplayName = `{titleRarity}Shiny Reward #{index}`,
            Description = `Obtain $Goal shiny{rarityText} unit{suffix} during Shiny Overflow to earn extra bonus rewards!`,
            Rewards = typeParameters.Rewards[index],
            LayoutOrder = typeIndex * 10 + index,

            Objectives = {
                ObtainAsset = {
                    Type = "ObtainAsset",
                    Description = `Obtain $Goal shiny{rarityText} unit{suffix}`,
                    Goal = goal,

                    Conditions = {
                        { CheckType = "Equals", Value = true, ValueName = "Shiny" },
                        if rarity then { CheckType = "Equals", Value = rarity, ValueName = "AssetRarity" } else nil
                    }
                }
            }
        }
    end
end

return Category
