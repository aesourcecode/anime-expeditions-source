local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventInfo = require(ReplicatedStorage:WaitForChild("Shared")
    :WaitForChild("Information")
    :WaitForChild("Events")
    :WaitForChild("HalloweenEvent"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = `Daily {EventInfo.DisplayName}`,
    RequiredEvent = "HalloweenEvent",
    BattlepassEXP = "HalloweenBattlepassEXP",
    LayoutOrder = -1,

    HideFromMenu = true,
    DataRequired = true,
    MaxQuests = 3,
    ResetTime = 60 * 60 * 24
}

Category.QuestRewards = {
    { Asset = "CandyCorn", Amount = 500 },
    { Asset = "HalloweenBattlepassEXP", Amount = 500 }
}

Category.Quests = {
    FinishMap = {
        DisplayName = `Daily Conqueror`,
        Rewards = Category.QuestRewards,
        LayoutOrder = 1,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = `Finish $Goal Soul Furnace run!`,
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "SoulFurnace" }
                }
            }
        }
    },
    ObtainAsset = {
        DisplayName = `Daily Collector`,
        Rewards = Category.QuestRewards,
        LayoutOrder = 2,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Collect $Goal $CandyCorn",
                Goal = 1000,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "CandyCorn" }
                }
            }
        }
    },
    Summon = {
        DisplayName = `Daily Summoner`,
        Rewards = Category.QuestRewards,
        LayoutOrder = 3,

        Objectives = {
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal units",
                Goal = 10,

                Conditions = {}
            }
        }
    }
}

return Category
