local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "The Collector",
    Gradient = Colors.Gradients.BrightPurple,

    HideFromMenu = true,
    Repeatable = false,
    DataRequired = false,
    IsAchievement = true,
    ObtainmentSearch = "Quest",

    Rewards = {
        { Asset = "Gem", Amount = 1000 },
        { Asset = "TraitReroll", Amount = 15 }
    }
}

Category.Quests = {
    Collector1 = {
        DisplayName = "Unit Collector I",
        Repeatable = false,
        LayoutOrder = 1,

        Objectives = {
            OwnUnits = {
                Type = "OwnAsset",
                Description = "Own $Goal different units.",

                Goal = 10,
                AssetType = "Unit",
                CountMode = "Unique",
                UniqueField = "Asset",

                LockOnComplete = true
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 500 }
        }
    },
    Collector2 = {
        DisplayName = "Unit Collector II",
        Repeatable = false,
        LayoutOrder = 2,

        Objectives = {
            OwnUnits = {
                Type = "OwnAsset",
                Description = "Own $Goal different units.",

                Goal = 30,
                AssetType = "Unit",
                CountMode = "Unique",
                UniqueField = "Asset",

                LockOnComplete = true
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 1000 }
        }
    },
    Collector3 = {
        DisplayName = "Unit Collector III",
        Repeatable = false,
        LayoutOrder = 3,

        Objectives = {
            OwnUnits = {
                Type = "OwnAsset",
                Description = "Own $Goal different units.",

                Goal = 45,
                AssetType = "Unit",
                CountMode = "Unique",
                UniqueField = "Asset",

                LockOnComplete = true
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 750 },
            { Asset = "Gold", Amount = 1500 },
            { Asset = "CollectorTitle" }
        }
    },
    Collector4 = {
        DisplayName = "Summoner I",
        Repeatable = false,
        LayoutOrder = 4,

        Objectives = {
            OwnUnits = {
                Type = "Summon",
                Description = "Summon $Goal units.",

                Goal = 10,
                Conditions = {
                    { CheckType = "Equals", Value = "Unit", ValueName = "AssetType" }
                }
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 250 },
            { Asset = "Gold", Amount = 500 }
        }
    },
    Collector5 = {
        DisplayName = "Summoner II",
        Repeatable = false,
        LayoutOrder = 5,

        Objectives = {
            OwnUnits = {
                Type = "Summon",
                Description = "Summon $Goal units.",

                Goal = 50,
                Conditions = {
                    { CheckType = "Equals", Value = "Unit", ValueName = "AssetType" }
                }
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 500 },
            { Asset = "Gold", Amount = 1000 }
        }
    },
    Collector6 = {
        DisplayName = "Summoner III",
        Repeatable = false,
        LayoutOrder = 6,

        Objectives = {
            OwnUnits = {
                Type = "Summon",
                Description = "Summon $Goal units.",

                Goal = 100,
                Conditions = {
                    { CheckType = "Equals", Value = "Unit", ValueName = "AssetType" }
                }
            }
        },

        Rewards = {
            { Asset = "Gem", Amount = 750 },
            { Asset = "Gold", Amount = 1500 }
        }
    }
}

return Category
