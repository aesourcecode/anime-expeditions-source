local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitHints = require(script.Parent.Parent.UnitHints)
local unitArray = TableUtils.Keys(UnitHints)

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Who Am I?",
    RequiredEvent = script.Name,
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    Goals = { 1, 5, 10, #unitArray },
    Rewards = {
        { { Asset = "EventCoin", Amount = 20 } },
        { { Asset = "EventCoin", Amount = 20 } },
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 100 } },
        { { Asset = "EventCoin", Amount = 50 } }
    }
}
for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest_{index}`] = {
        DisplayName = `Detective #{index}`,
        Rewards = Parameters.Rewards[index],
        LayoutOrder = index,

        Objectives = {
            WhoAmI = {
                Type = "WhoAmI",
                Description = `Guess $Goal unit{suffix} correctly`,
                Goal = goal,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true }
                }
            }
        }
    }
end

Category.Quests[`Quest_Secret`] = {
    DisplayName = `Secret Detective`,
    Rewards = Parameters.Rewards[5],
    LayoutOrder = 10,

    Objectives = {
        WhoAmI = {
            Type = "WhoAmI",
            Description = `Guess $Goal Secret-rarity units correctly`,
            Goal = 5,

            Conditions = {
                { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                { CheckType = "Equals", ValueName = "AssetRarity", Value = "Secret" }
            }
        }
    }
}

return Category
