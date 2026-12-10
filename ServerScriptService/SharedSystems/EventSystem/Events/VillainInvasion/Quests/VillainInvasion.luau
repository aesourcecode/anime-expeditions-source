local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Maps = require(Shared:WaitForChild("Information"):WaitForChild("Maps"))

local orderedActs = Maps:GetOrderedActs(script.Name, script.Name)
local questCount = 0

const ACT_QUESTS = {
    [1] = { { [1] = 500 }, { [5] = 1000 }, { [10] = 2000 } },
    [2] = { { [1] = 500 }, { [5] = 1000 }, { [10] = 2000 } },
    [3] = { { [1] = 500 }, { [5] = 1000 }, { [10] = 2000 } },
    [4] = { { [1] = 2500 }, { [5] = 5000 } }
}

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Villain Invasion",
    RequiredEvent = "VillainInvasion",
    HideFromMenu = true,

    BattlepassEXP = "VillainBattlepassEXP"
}

Category.Quests = {}

for actIndex, quests in ACT_QUESTS do
    local actName = orderedActs[actIndex]

    for questIndex, parameters in quests do
        local displayAct = if not string.find(actName, "Act") then `{actName} Mode` else "$ActName"
        local goal, rewardAmount = next(parameters)
        local suffix = if goal == 1 then "" else "s"

        local conditions = {
            { CheckType = "Equals", ValueName = "IsVictory", Value = true },
            { CheckType = "Equals", ValueName = "Gamemode", Value = "VillainInvasion" },
            { CheckType = "Equals", ValueName = "MapName", Value = "VillainInvasion" },
            { CheckType = "Equals", ValueName = "ActName", Value = actName }
        }
        if actIndex == 4 then
            table.insert(conditions, { CheckType = "Equals", ValueName = "HasRequiredAssets", Value = true })
        end

        questCount += 1
        Category.Quests[`ClearAct{actIndex}{questIndex}`] = {
            DisplayName = `{actName} Conqueror #{questIndex}`,
            LayoutOrder = questIndex * 10 + actIndex,

            Rewards = {
                { Asset = "VillainCurrency", Amount = rewardAmount },
                { Asset = "VillainBattlepassEXP", Amount = 500 * questIndex }
            },

            Objectives = {
                FinishMap = {
                    Type = "FinishMap",
                    Description = `Complete {displayAct} of ${script.Name}{script.Name} $Goal time{suffix}`,
                    Goal = goal,

                    Conditions = conditions
                }
            }
        }
    end
end

Category.Quests.CompleteAll = {
    DisplayName = "Complete Villain Invasion",
    Special = true,
    LayoutOrder = 1000,

    Objectives = {
        ClaimQuest = {
            Type = "ClaimQuest",
            Description = "Complete $Goal non-daily Villain Invasion quests",

            Goal = questCount,

            Conditions = {
                { CheckType = "Equals", Value = "VillainInvasion", ValueName = "QuestCategory" }
            }
        }
    },

    Rewards = {
        { Asset = "VillainCurrency", Amount = 5000 },
        { Asset = "VillainBattlepassEXP", Amount = 5000 },
        { Asset = "VillainInvasionMapBanner", Amount = 1 }
    }
}

return Category
