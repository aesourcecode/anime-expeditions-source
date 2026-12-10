local Daily = {}

Daily.CategoryInfo = {
    DisplayName = "Daily",
    Repeatable = false,

    ObtainmentSearch = "Category",
    DataRequired = true,
    MaxQuests = 6,

    ResetTime = 60 * 60 * 24
}

local defaultRewards = {
    { Asset = "BattlepassEXP", Amount = 400 },
    { Asset = "Gold", Amount = 250 },
    { Asset = "Gem", Amount = 500 }
}

Daily.Quests = {
    ClearStages = {
        DisplayName = "Complete Stages",

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any stage $Goal times",

                Goal = 10,

                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
                }
            }
        },

        Rewards = defaultRewards
    },

    SpendGems = { --
        DisplayName = "Spend Gems",

        Objectives = {
            SpendAsset = {
                Type = "SpendAsset",
                Description = "Spend $Goal gems",

                Goal = 1_500,

                Conditions = {
                    { CheckType = "Equals", Value = "Gem", ValueName = "AssetName" }
                }
            }
        },

        Rewards = defaultRewards
    },

    SpendGold = { --
        DisplayName = "Spend Gold",

        Objectives = {
            SpendAsset = {
                Type = "SpendAsset",
                Description = "Spend $Goal gold",

                Goal = 10_000,

                Conditions = {
                    { CheckType = "Equals", Value = "Gold", ValueName = "AssetName" }
                }
            }
        },

        Rewards = defaultRewards
    },

    InfiniteWaves = {
        DisplayName = "Clear Infinite Waves",
        MinimumLevel = 5,

        Objectives = {
            ClearWave = {
                Type = "ClearWave",
                Description = "Clear $Goal waves in any $Infinite",

                Goal = 100,

                Conditions = {
                    { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" }
                }
            }
        },

        Rewards = defaultRewards
    },

    ClearMastery = {
        DisplayName = "Complete Mastery Stages",
        MinimumLevel = 10,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any $Mastery stage $Goal times",

                Goal = 10,

                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" }
                }
            }
        },

        Rewards = defaultRewards
    },

    CompleteChallenge = { --
        DisplayName = "Complete Regular Challenge",

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any regular $Challenge $Goal times",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = "Challenge", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = "Regular", ValueName = "ChallengeType" }
                }
            }
        },

        Rewards = defaultRewards
    },

    TakedownBosses = {
        DisplayName = "Takedown Bosses",

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Takedown $Goal bosses",

                Goal = 20,

                Conditions = {
                    { CheckType = "Equals", Value = "Boss", ValueName = "EnemyTypeKey" }
                }
            }
        },

        Rewards = defaultRewards
    },

    Summon = {
        DisplayName = "Summon",

        Objectives = {
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal units",

                Goal = 50,

                Conditions = {}
            }
        },
        Rewards = defaultRewards
    },

    CompleteAll = {
        DisplayName = "Complete Daily Quests",
        Special = true,

        Objectives = {
            ClaimQuest = {
                Type = "ClaimQuest",
                Description = "Complete $Goal daily quests",

                Goal = Daily.CategoryInfo.MaxQuests,

                Conditions = {
                    { CheckType = "Equals", Value = "Daily", ValueName = "QuestCategory" }
                }
            }
        },

        Rewards = {
            { Asset = "Gold", Amount = 1000 },
            { Asset = "Gem", Amount = 1000 },
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "BattlepassEXP", Amount = 4_000 }
        }
    }
}

return Daily
