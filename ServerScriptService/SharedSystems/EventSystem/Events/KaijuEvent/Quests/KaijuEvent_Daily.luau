-- Monster Clash daily missions: each player gets MaxQuests random quests from this pool
-- every reset (picked by CategoryHandlers.KaijuEvent_Daily)
local Category = {}

local REWARD = "KaijuEventCurrency" -- placeholder until the Kaiju event currency exists
local FULL_STOCKS = 3 -- default starting stocks, so AtLeast this means nothing leaked
local VICTORY = { CheckType = "Equals", ValueName = "IsVictory", Value = true }

Category.CategoryInfo = {
    DisplayName = "Monster Clash Daily",
    RequiredEvent = "KaijuEvent",
    HideFromMenu = true,

    DataRequired = true,
    MaxQuests = 3,
    ResetTime = 60 * 60 * 24
}

Category.Quests = {
    TeamUp = {
        DisplayName = "Team Up",
        LayoutOrder = 1,
        Rewards = { { Asset = REWARD, Amount = 75 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages with another player",
                Goal = 3,

                Conditions = {
                    VICTORY,
                    { CheckType = "AtLeast", ValueName = "PlayerCount", Value = 2 }
                }
            }
        }
    },
    NoLeaks = {
        DisplayName = "Hold the Line",
        LayoutOrder = 2,
        Rewards = { { Asset = REWARD, Amount = 75 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages without losing a stock",
                Goal = 3,

                Conditions = {
                    VICTORY,
                    { CheckType = "AtLeast", ValueName = "Stocks", Value = FULL_STOCKS }
                }
            }
        }
    },
    HardStages = {
        DisplayName = "Hard Mode",
        LayoutOrder = 3,
        Rewards = { { Asset = REWARD, Amount = 75 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages on Hard",
                Goal = 3,

                Conditions = {
                    VICTORY,
                    { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
                }
            }
        }
    },
    FlameTeam = {
        DisplayName = "Flame Team",
        LayoutOrder = 4,
        Rewards = { { Asset = REWARD, Amount = 75 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages with 2+ Flame units placed",
                Goal = 3,

                Conditions = {
                    VICTORY,
                    { CheckType = "AtLeast", ValueName = "TotalFlamePlaced", Value = 2 }
                }
            }
        }
    },
    HydroTeam = {
        DisplayName = "Hydro Team",
        LayoutOrder = 5,
        Rewards = { { Asset = REWARD, Amount = 75 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal stages with 2+ Hydro units placed",
                Goal = 3,

                Conditions = {
                    VICTORY,
                    { CheckType = "AtLeast", ValueName = "TotalHydroPlaced", Value = 2 }
                }
            }
        }
    },
    RegularChallenge = {
        DisplayName = "Challenger",
        LayoutOrder = 6,
        Rewards = { { Asset = REWARD, Amount = 75 } },

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Clear $Goal regular $Challenge",
                Goal = 1,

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
