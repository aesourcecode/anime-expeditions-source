local Category = {}

Category.CategoryInfo = {
    DisplayName = "Elemental Weather",
    RequiredEvent = "ElementalWeather",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    Goals = { 5, 5, 5, 5 },
    Gamemodes = { "Story", "Raid", "Challenge", "Mastery" },
    Rewards = {
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 40 } }
    }
}

for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"
    local gamemode = Parameters.Gamemodes[index]

    Category.Quests[`Quest{index}`] = {
        DisplayName = `Elemental Weather #{index}`,
        Description = `Defeat $Goal of any {gamemode} stages while a unit with the current Elemental Weather's element is on your team!`,
        Rewards = Parameters.Rewards[index],

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = `Win any {gamemode} stage!`,
                Goal = goal,

                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = gamemode, ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = true, ValueName = "HasElementalWeatherUnit" }
                }
            }
        }
    }
end

return Category
