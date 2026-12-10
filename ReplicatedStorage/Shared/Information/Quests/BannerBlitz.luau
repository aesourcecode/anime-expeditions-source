local Category = {}

Category.CategoryInfo = {
    DisplayName = "Banner Blitz",
    RequiredEvent = "BannerBlitz",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    Goals = { 20, 50, 100, 1, 5 },
    Rewards = {
        { { Asset = "EventCoin", Amount = 20 } },
        { { Asset = "EventCoin", Amount = 50 } },
        { { Asset = "EventCoin", Amount = 100 } },
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 200 } }
    }
}
for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"
    local rarity = if index > 3 then "Mythic" else nil
    local rarityText = rarity and ` {rarity}` or ""

    Category.Quests[`Quest{index}`] = {
        DisplayName = `Summon Reward #{index}`,
        -- Description =
        -- `Summon $Goal {rarity or ""} unit{suffix} during Banner Blitz to earn extra bonus rewards!`,
        Description = `Summon $Goal{rarityText} unit{suffix} during Banner Blitz to earn extra bonus rewards!`,
        Rewards = Parameters.Rewards[index],

        Objectives = {
            SummonUnit = {
                Type = "Summon",
                -- Description = `Summon $Goal {rarity or ""} unit{suffix}`,
                Description = `Summon $Goal{rarityText} unit{suffix}`,
                Goal = goal,

                Conditions = rarity and {
                    { CheckType = "Equals", Value = rarity, ValueName = "AssetRarity" }
                } or {}
            }
        }
    }
end

return Category
