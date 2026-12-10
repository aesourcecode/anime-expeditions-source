local Weekly = {}

Weekly.CategoryInfo = {
    DisplayName = "Weekly",
    Repeatable = false,

    ObtainmentSearch = "Category",
    DataRequired = true,
    MaxQuests = 6,

    ResetTime = 60 * 60 * 24 * 7
}

local defaultRewards = {
    { Asset = "BattlepassEXP", Amount = 1_000 },
    { Asset = "Gold", Amount = 5000 },
    { Asset = "Gem", Amount = 2500 }
}

Weekly.Quests = {
    ClearStages = {
        DisplayName = "Complete Stages",

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any stage $Goal times",

                Goal = 50,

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

                Goal = 20_000,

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

                Goal = 50_000,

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

                Goal = 500,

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

                Goal = 25,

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

                Goal = 10,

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

                Goal = 50,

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

                Goal = 300,

                Conditions = {}
            }
        },

        Rewards = defaultRewards
    },

    CompleteAll = {
        DisplayName = "Complete Weekly Quests",
        Special = true,

        Objectives = {
            ClaimQuest = {
                Type = "ClaimQuest",
                Description = "Complete $Goal weekly quests",

                Goal = Weekly.CategoryInfo.MaxQuests,

                Conditions = {
                    { CheckType = "Equals", Value = "Weekly", ValueName = "QuestCategory" }
                }
            }
        },

        Rewards = {
            { Asset = "Gold", Amount = 10000 },
            { Asset = "Gem", Amount = 5000 },
            { Asset = "TraitReroll", Amount = 15 },
            { Asset = "BattlepassEXP", Amount = 10_000 }
        }
    }
}

return Weekly
