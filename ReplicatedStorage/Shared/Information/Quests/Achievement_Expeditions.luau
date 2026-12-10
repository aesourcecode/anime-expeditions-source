local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Expedition",
    Gradient = Colors.Gradients.Cyan,

    HideFromMenu = true,
    Repeatable = false,
    DataRequired = false,
    IsAchievement = true,
    ObtainmentSearch = "Quest",

    Rewards = {
        { Asset = "Gem", Amount = 1000 },
        { Asset = "TraitReroll", Amount = 15 },
        { Asset = "ExpeditionCoin", Amount = 500 }
    }
}

Category.Quests = {
    Expedition1 = {
        DisplayName = "The Hero's Journey",
        Repeatable = false,
        LayoutOrder = 1,

        Objectives = {
            NodeReached = {
                Type = "NodeReached",
                Description = "Reach the 3rd Map Node on Skull 3 Difficulty on any map",

                Goal = 1,
                Conditions = {
                    { CheckType = "Equals", Value = 3, ValueName = "DifficultyLevel" },
                    { CheckType = "Equals", Value = 3, ValueName = "TotalNodes" }
                }
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 500 },
            { Asset = "ExpeditionCoin", Amount = 250 }
        }
    },
    Expedition2 = {
        DisplayName = "Maximum Output",
        Repeatable = false,
        LayoutOrder = 1,

        Objectives = {
            CursedSummonerDeath = {
                Type = "CursedSummonerDeath",
                Description = "Kill the Cursed Summoner Boss before he summons more than 3 times.",

                Goal = 1
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 500 },
            { Asset = "ExpeditionCoin", Amount = 250 }
        }
    },
    Expedition3 = {
        DisplayName = "Meteoric Success",
        Repeatable = false,
        LayoutOrder = 1,

        Objectives = {
            ZRainbowShard = {
                Type = "ZRainbowShard",
                Description = "Hit the highest possible stat Rainbow Shard from an anvil",

                Goal = 1
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 500 },
            { Asset = "ExpeditionCoin", Amount = 250 }
        }
    },
    Expedition4 = {
        DisplayName = "Elementalist",
        Repeatable = false,
        LayoutOrder = 1,

        Objectives = {
            SetObtained = {
                Type = "SetObtained",
                Description = "Obtain 9 different Elemental Cards within the same run, activating the 3rd tier Elementalism set.",

                Goal = 1,
                Conditions = {
                    { CheckType = "Equals", Value = "Elemental3", ValueName = "Set" }
                }
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 500 },
            { Asset = "ExpeditionCoin", Amount = 250 }
        }
    }
}

return Category
