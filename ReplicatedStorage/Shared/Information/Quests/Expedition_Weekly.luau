local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Milestones = require(ReplicatedStorage.Shared.Information.Expeditions.Milestones)

local Weekly = {}

Weekly.CategoryInfo = {
    DisplayName = "Weekly Expedition",
    Repeatable = false,
    HideFromMenu = true,
    ClaimAllAllowed = true,

    DataRequired = true,
    MaxQuests = 3,

    ResetTime = 60 * 60 * 24 * 7
}

local defaultRewards = {
    -- { Asset = "Gold", Amount = 500}, { Asset = "Gem", Amount = 500}, { Asset =
    -- "ExpeditionCoin", Amount = 250 },
}

Weekly.Quests = {
    CompleteMap = {
        DisplayName = "Extraction",

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Extract from any map $Goal times",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = "Expedition", ValueName = "Gamemode" }
                }
            }
        },

        Rewards = defaultRewards
    },

    CollectItem = {
        DisplayName = "Expedition Collector",

        Objectives = {
            FinishMap = {
                Type = "ObtainAsset",
                Description = "Collect $Goal $ExpeditionCoin",

                Goal = 1000,

                Conditions = {
                    { CheckType = "Equals", Value = "ExpeditionCoin", ValueName = "AssetName" },
                    { CheckType = "NotEquals", Value = "Refund", ValueName = "SourceType" }
                }
            }
        },

        Rewards = defaultRewards
    },

    DefeatEnemy = {
        DisplayName = "Defeat Enemies",

        Objectives = {
            FinishMap = {
                Type = "Takedowns",
                Description = "Get $Goal Takedowns in Expeditions",

                Goal = 5000,

                Conditions = {
                    { CheckType = "Equals", Value = "Expedition", ValueName = "Gamemode" }
                }
            }
        },

        Rewards = defaultRewards
    },

    Leveling = {
        DisplayName = "Payload Level",

        Objectives = {
            FinishMap = {
                Type = "PayloadLevel",
                Description = "Reach Payload level $Goal in a single run",
                Goal = 10,

                CountMode = "MaxValue",
                ValueField = "Level",
                Conditions = {}
            }
        },

        Rewards = defaultRewards
    },

    StatAnvils = {
        DisplayName = "Stat Booster",

        Objectives = {
            FinishMap = {
                Type = "PurchaseStatAnvil",
                Description = "Purchase $Goal Stat Anvils",

                Goal = 20,

                Conditions = {}
            }
        },

        Rewards = defaultRewards
    }
}

for _, questInfo in Weekly.Quests do
    for _, objectiveInfo in questInfo.Objectives do
        objectiveInfo.Description ..= ` (+{Milestones.QuestMilestoneReward} EXP)`
    end
end

return Weekly
