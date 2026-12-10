-- Monster Clash weekly missions: each player gets MaxQuests random quests from this pool
-- every reset (picked by CategoryHandlers.KaijuEvent_Weekly)
local Category = {}

local REWARD = "KaijuEventCurrency" -- placeholder until the Kaiju event currency exists
local VICTORY = { CheckType = "Equals", ValueName = "IsVictory", Value = true }

Category.CategoryInfo = {
    DisplayName = "Monster Clash Weekly",
    RequiredEvent = "KaijuEvent",
    HideFromMenu = true,

    DataRequired = true,
    MaxQuests = 3,
    ResetTime = 60 * 60 * 24 * 7
}

Category.Quests = {
    -- The repeatable missions, scaled up
    ClearStages = {
        DisplayName = "Clear Stages",
        LayoutOrder = 1,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages",
                Goal = 15,

                Conditions = { VICTORY }
            }
        }
    },
    DefeatBosses = {
        DisplayName = "Defeat Bosses",
        LayoutOrder = 2,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal bosses",
                Goal = 30,

                Conditions = {
                    { CheckType = "Equals", ValueName = "EnemyTypeKey", Value = "Boss" }
                }
            }
        }
    },
    ClearWaves = {
        DisplayName = "Clear Waves",
        LayoutOrder = 3,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            ClearWave = {
                Type = "ClearWave",
                Description = "Clear $Goal waves",
                Goal = 300
            }
        }
    },

    InfiniteWave = {
        DisplayName = "Endless Push",
        LayoutOrder = 4,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            ClearWave = {
                Type = "ClearWave",
                Description = "Reach wave 50 in $Infinite",
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Infinite" },
                    { CheckType = "AtLeast", ValueName = "Wave", Value = 50 }
                }
            }
        }
    },
    ClearMastery = {
        DisplayName = "Mastery Run",
        LayoutOrder = 5,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal $Mastery stages",
                Goal = 10,

                Conditions = {
                    VICTORY,
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Mastery" }
                }
            }
        }
    },
    ClearChallenges = {
        DisplayName = "Challenger",
        LayoutOrder = 6,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal regular $Challenge",
                Goal = 5,

                Conditions = {
                    VICTORY,
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" },
                    { CheckType = "Equals", ValueName = "ChallengeType", Value = "Regular" }
                }
            }
        }
    }
}

return Category
