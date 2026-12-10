local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

local Category = {}

Category.CategoryInfo = {
    DisplayName = "West City",
    Gradient = Colors.Gradients.BrightGreen,
    ObtainmentSearch = true,
    -- HideFromMenu = true,

    Repeatable = false
    -- DataRequired = true,
}

Category.Quests = {}

Category.Quests.Gohan = {
    DisplayName = `The Scholar's Trial`,
    Description = `Every prodigy has an untapped limit. Train, gather strength, and prove yourself in battle. Face the final trial and claim your true power.`,
    Repeatable = true,

    Rewards = {
        { Asset = "Gohan", RollShiny = true }
    },

    Objectives = {
        EvolveUnit = {
            Type = "EvolveUnit",
            Description = "Evolve $Goal unit",
            LayoutOrder = 1,
            Goal = 1
        },
        MasteryWestCity = {
            Type = "FinishMap",
            Description = "Complete $MasteryWestCity $Goal time",
            LayoutOrder = 2,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                { CheckType = "Equals", ValueName = "Gamemode", Value = "Mastery" },
                { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" }
            }
        },
        ExpeditionMaterial4 = {
            Type = "ObtainAsset",
            Description = "Collect $Goal $ExpeditionMaterial4",
            LayoutOrder = 3,

            Goal = 350,

            Conditions = {
                { CheckType = "Equals", ValueName = "AssetName", Value = "ExpeditionMaterial4" }
            }
        },
        GokuSS1ClearWave = {
            Type = "ClearWave",
            Description = `Clear $Goal Waves with $GokuSS1EVO.`,
            LayoutOrder = 4,
            Goal = 150,

            Conditions = {
                { CheckType = "AnyOf", Value = "GokuSS1EVO", ValueName = "EquippedUnits" }
            }
        },
        CellClearWave = {
            Type = "ClearWave",
            Description = `Clear $Goal Waves with $CellEVO.`,
            LayoutOrder = 5,
            Goal = 150,

            Conditions = {
                { CheckType = "AnyOf", Value = "CellEVO", ValueName = "EquippedUnits" }
            }
        },
        DefeatExpeditionBoss = {
            Type = "DefeatExpeditionBoss",
            Description = "Clear a Boss Node on $WestCityExpedition difficulty 3",
            LayoutOrder = 6,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "WestCityExpedition", ValueName = "MapName" },
                { CheckType = "Equals", Value = 3, ValueName = "DifficultyLevel" }
            }
        },
        Tournament = {
            Type = "FinishMap",
            Description = "Participate in $Goal $Tournament",
            LayoutOrder = 7,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "Gamemode", Value = "Tournament" }
            }
        },
        GohanTrial = {
            Type = "FinishMap",
            Description = "Complete $Gohan's Trial",
            LayoutOrder = 8,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                { CheckType = "Equals", ValueName = "Gamemode", Value = "Trial" },
                { CheckType = "Equals", ValueName = "TrialUnit", Value = "Gohan" }
            }
        }
    }
}

Category.Quests.Cell1 = {
    Chapter = "Cell",
    DisplayName = `Perfection's Trial`,
    Description = `A being engineered for perfection has issued its challenge. Defeat its trial to prove nothing is truly perfect.`,
    -- AutoClaimOnCompletion = true,

    Rewards = {
        { Asset = "CellEquipment", Amount = 1 },
        { Asset = "EquipmentReroll", Amount = 15 }
    },

    Objectives = {
        FinishMap = {
            Type = "FinishMap",
            Description = "Complete $Cell's Special Trial",

            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                { CheckType = "Equals", ValueName = "Gamemode", Value = "Trial" },
                { CheckType = "Equals", ValueName = "TrialUnit", Value = "CellEquipment" }
            }
        }
    }
}

-- Category.Quests.Gohan1 = { Chapter = "Gohan", DisplayName = `Hidden Potential`,
-- Description =
-- `Every prodigy has an untapped limit. Evolve one of your units to break through it.`,
-- Rewards = { { Asset = "Gem", Amount = 500 } },

--  Objectives = { EvolveUnit = { Type = "EvolveUnit", Description = "Evolve $Goal unit",

--          Goal = 1,
--      },
--  }, } Category.Quests.Gohan2 = { Chapter = "Gohan", DisplayName = `Trial at the Ruins`,
--  Description =
--  `West City lies in ruins, and only mastery of the fight will prove you're ready to move forward.`,
--  Rewards = { { Asset = "TraitReroll", Amount = 5 } },

--  Objectives = { FinishMap = { Type = "FinishMap", Description = "Complete
--  $MasteryWestCity $Goal time",

--          Goal = 1,

--          Conditions = {
--              {CheckType = "Equals", ValueName = "IsVictory", Value = true},
--              {CheckType = "Equals", ValueName = "Gamemode", Value = "Mastery"},
--              {CheckType = "Equals", ValueName = "MapName", Value = "WestCity"},
--          },
--      },
--  }, } Category.Quests.Gohan3 = { Chapter = "Gohan", DisplayName =
--  `Stockpiling Resources`, Description =
--  `Growth takes fuel. Gather the materials you'll need to keep your roster evolving.`,
--  Rewards = { { Asset = "EquipmentReroll", Amount = 15 } },

--  Objectives = { ObtainAsset = { Type = "OwnAsset", Description =
--  `Obtain $Goal $ExpeditionMaterial4`, AssetType = "Unit", Goal = 350,

--          Conditions = {
--              {CheckType = "Equals", Value = "ExpeditionMaterial4", ValueName = "Asset"},
--          },
--      },
--  }, } Category.Quests.Gohan4 = { Chapter = "Gohan", DisplayName = `Legendary Backup`,
--  Description =
--  `Fight alongside the strongest warrior around and clear as many waves as you can together.`,
--  Rewards = { { Asset = "Gem", Amount = 500 } },

--  Objectives = { ClearWave = { Type = "ClearWave", Description =
--  `Clear $Goal Waves with $GokuSS1.`, Goal = 150,

--          Conditions = {
--              {CheckType = "AnyOf", Value = "GokuSS1", ValueName = "EquippedUnits"}
--          }
--      },
--  }, } Category.Quests.Gohan5 = { Chapter = "Gohan", DisplayName = `Perfect Opposition`,
--  Description =
--  `An engineered menace joins your side for now. Put its power to the test across the waves.`,
--  Rewards = { { Asset = "TraitReroll", Amount = 5 } },

--  Objectives = { ClearWave = { Type = "ClearWave", Description =
--  `Clear $Goal Waves with $Cell.`, Goal = 150,

--          Conditions = {
--              {CheckType = "AnyOf", Value = {"Cell", "CellEVO"}, ValueName = "EquippedUnits"}
--          }
--      },
--  }, } Category.Quests.Gohan6 = { Chapter = "Gohan", DisplayName =
--  `Guardian of the Ruins`, Description =
--  `Something powerful has made West City's expedition its territory. Take it down at full difficulty.`,
--  Rewards = { { Asset = "EquipmentReroll", Amount = 15 } },

--  Objectives = { DefeatExpeditionBoss = { Type = "DefeatExpeditionBoss", Description =
--  "Clear a Boss Node on $WestCityExpedition difficulty 3", Goal = 1, Conditions = {
--  {CheckType = "Equals", Value = "WestCityExpedition", ValueName = "MapName"},
--  {CheckType = "Equals", Value = 3, ValueName = "DifficultyLevel"}, } }, }, }
--  Category.Quests.Gohan7 = { Chapter = "Gohan", DisplayName = `Stepping Into the Arena`,
--  Description =
--  `It's time to test yourself against real competition. Take part in a tournament.`,
--  Rewards = { { Asset = "Gem", Amount = 500 } },

--  Objectives = { FinishMap = { Type = "FinishMap", Description = "Participate in $Goal
--  $Tournament",

--          Goal = 1,

--          Conditions = {
--              {CheckType = "Equals", ValueName = "Gamemode", Value = "Tournament"},
--          },
--      },
--  }, } Category.Quests.Gohan8 = { Chapter = "Gohan", Prerequisites =
--  {"Gohan1","Gohan2","Gohan3","Gohan4","Gohan5","Gohan6","Gohan7"}, DisplayName =
--  `The Scholar's Awakening`, Description =
--  `You've trained, gathered strength, and proven yourself in battle. Now face the final trial and claim your true power.`,
--  Rewards = { { Asset = "Gohan" }, { Asset = "TraitReroll", Amount = 15 }, },

--  Objectives = { FinishMap = { Type = "FinishMap", Description = "Complete $Gohan's
--  Trial",

--          Goal = 1,

--          Conditions = {
--              {CheckType = "Equals", ValueName = "IsVictory", Value = true},
--              {CheckType = "Equals", ValueName = "Gamemode", Value = "Trial"},
--              {CheckType = "Equals", ValueName = "TrialUnit", Value = "Gohan"},
--          },
--      },
--  }, }

return Category
