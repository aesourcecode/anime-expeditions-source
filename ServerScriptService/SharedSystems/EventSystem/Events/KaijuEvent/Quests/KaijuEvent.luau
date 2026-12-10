-- Monster Clash missions Repeatable: regular modes, resets when claimed Event: Monster
-- Clash gamemode, complete once
local Category = {}

local REWARD = "KaijuEventCurrency" -- placeholder until the Kaiju event currency exists
local FULL_STOCKS = 3 -- default starting stocks, so AtLeast this means nothing leaked
local KAIJU_MODE = { CheckType = "Equals", ValueName = "Gamemode", Value = "KaijuEvent" }

Category.CategoryInfo = {
    DisplayName = "Monster Clash",
    RequiredEvent = "KaijuEvent",
    HideFromMenu = true
}

Category.Quests = {
    -- Repeatable
    ClearStages = {
        DisplayName = "Clear Stages",
        LayoutOrder = 1,
        Repeatable = true,
        Rewards = { { Asset = REWARD, Amount = 25 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages",
                Goal = 5,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true }
                }
            }
        }
    },
    DefeatBosses = {
        DisplayName = "Defeat Bosses",
        LayoutOrder = 2,
        Repeatable = true,
        Rewards = { { Asset = REWARD, Amount = 25 } },

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal bosses",
                Goal = 10,

                Conditions = {
                    { CheckType = "Equals", ValueName = "EnemyTypeKey", Value = "Boss" }
                }
            }
        }
    },
    ClearWaves = {
        DisplayName = "Clear Waves",
        LayoutOrder = 3,
        Repeatable = true,
        Rewards = { { Asset = REWARD, Amount = 25 } },

        Objectives = {
            ClearWave = {
                Type = "ClearWave",
                Description = "Clear $Goal waves",
                Goal = 100
            }
        }
    },

    -- Event
    PlayMonsterClash = {
        DisplayName = "Enter the Clash",
        LayoutOrder = 11,
        Rewards = { { Asset = REWARD, Amount = 150 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Play Monster Clash $Goal times",
                Goal = 10,

                Conditions = { KAIJU_MODE }
            }
        }
    },
    FlawlessClash = {
        DisplayName = "Flawless Clash",
        LayoutOrder = 12,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear Monster Clash without losing a stock",
                Goal = 1,

                Conditions = {
                    KAIJU_MODE,
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "AtLeast", ValueName = "Stocks", Value = FULL_STOCKS }
                }
            }
        }
    },
    SpeedClash = {
        DisplayName = "Speed Clash",
        LayoutOrder = 13,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear Monster Clash in under 8 minutes",
                Goal = 1,

                Conditions = {
                    KAIJU_MODE,
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "AtMost", ValueName = "TotalTime", Value = 8 * 60 }
                }
            }
        }
    },
    KaijuHunter = {
        DisplayName = "Monster Hunter",
        LayoutOrder = 14,
        Rewards = { { Asset = REWARD, Amount = 150 } },

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal monsters in Monster Clash",
                Goal = 100,

                Conditions = {
                    KAIJU_MODE,
                    { CheckType = "AnyOf", ValueName = "EnemyType", Value = { "Basic 1", "Elite 1", "Boss 1" } }
                }
            }
        }
    },
    MergeBreaker = {
        DisplayName = "Merge Breaker",
        LayoutOrder = 15,
        Rewards = { { Asset = REWARD, Amount = 250 } },

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal merged monsters in Monster Clash",
                Goal = 10,

                Conditions = {
                    KAIJU_MODE,
                    { CheckType = "AnyOf", ValueName = "EnemyType", Value = { "Elite 3", "Boss 3" } }
                }
            }
        }
    }
}

return Category
