local Category = {}

Category.CategoryInfo = {
    DisplayName = "Summer Fishing",
    RequiredEvent = "Summer2026Event",
    HideFromMenu = true
}

Category.Quests = {}

local goals = { 100, 150, 200 }
local rewards = { 500, 2500, 5000 }
for index, goal in goals do
    Category.Quests[`Survive{goal}Waves`] = {
        DisplayName = `Survive {goal} Waves`,
        LayoutOrder = 100 + goal,

        Rewards = {
            { Asset = "SummerCurrency", Amount = rewards[index] }
        },

        Objectives = {
            FinishMap = {
                Type = "ClearWave",
                Description = `Clear Wave $Wave.`,
                Goal = 1,

                Conditions = {
                    { CheckType = "AtLeast", Value = goal, ValueName = "Wave" },
                    { CheckType = "Equals", Value = "Event", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = "Summer2026Event", ValueName = "EventId" }
                }
            }
        }
    }
end

Category.Quests.CollectSandDollars = {
    DisplayName = `Collect Sand Dollars`,
    LayoutOrder = 1,

    Rewards = {
        { Asset = "SummerCapsule", Amount = 15 }
    },

    Objectives = {
        ObtainAsset = {
            Type = "ObtainAsset",
            Description = `Collect $Goal $SummerCurrency`,
            Goal = 1000,

            Conditions = {
                { CheckType = "Equals", ValueName = "AssetName", Value = "SummerCurrency" }
            }
        }
    }
}

Category.Quests.SurviveStorms = {
    DisplayName = `Survive A Storm`,
    LayoutOrder = 1,

    Rewards = {
        { Asset = "SummerCapsule", Amount = 25 }
    },

    Objectives = {
        SummerStormSurvive = {
            Type = "SummerStormSurvive",
            Description = `Survive $Goal Storms`,
            Goal = 15
        }
    }
}

Category.Quests.FishUnits = {
    DisplayName = `Fish Up Units`,
    LayoutOrder = 1,

    Rewards = {
        { Asset = "SummerCurrency", Amount = 500 }
    },

    Objectives = {
        CatchFish = {
            Type = "CatchFish",
            Description = `Fish up $Goal Units`,
            Goal = 25,

            Conditions = {
                { CheckType = "Equals", Value = "Unit", ValueName = "AssetType" }
            }
        }
    }
}

Category.Quests.MythicTome = {
    DisplayName = `Fish Up Mythic Tome`,
    LayoutOrder = 2,

    Rewards = {
        { Asset = "SummerCurrency", Amount = 250 }
    },

    Objectives = {
        CatchFish = {
            Type = "CatchFish",
            Description = `Fish up any Mythic Tome`,
            Goal = 1,

            Conditions = {
                { CheckType = "AnyOf", Value = { "ExpeditionTome", "EquipmentTome" }, ValueName = "Asset" },
                { CheckType = "Equals", Value = "Mythic", ValueName = "Rarity" }
            }
        }
    }
}

Category.Quests.UnboundTraitTome = {
    DisplayName = `Fish Up an Unbound Trait Tome`,
    LayoutOrder = 3,

    Rewards = {
        { Asset = "SummerCapsule", Amount = 15 }
    },

    Objectives = {
        CatchFish = {
            Type = "CatchFish",
            Description = `Fish up an Unbound Trait Tome`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "ExpeditionTome", ValueName = "Asset" },
                { CheckType = "Equals", Value = "Unbound", ValueName = "Trait" }
            }
        }
    }
}

Category.Quests.BossKill = {
    DisplayName = `Defeat Sharkfang Boss`,
    LayoutOrder = 4,

    Rewards = {
        { Asset = "SummerCurrency", Amount = 2500 }
    },

    Objectives = {
        Takedowns = {
            Type = "Takedowns",
            Description = `Defeat and takedown Sharkfang Boss`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "Event", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = "Summer2026Event", ValueName = "MapName" },
                { CheckType = "Equals", Value = "Sharkfang", ValueName = "EnemyName" }
            }
        }
    }
}

return Category
