local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

local CidName = Information:GetAssetDisplayName("Cid")
local CidTrialName = Information.UnitTrials:GetDisplayName("Cid", CidName)

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Halloween Event",
    RequiredEvent = "HalloweenDoors",
    HideFromMenu = true,
    HideObtainment = true,
    DataRequired = true,
    Repeatable = false
}

Category.Quests = {}

Category.Quests.ObtainCid = {
    DisplayName = `Obtain {CidName}`,
    Description = `Obtain {CidName}.`,
    LayoutOrder = 1,
    Rewards = {
        { Asset = "CandyCorn", Amount = 100 },
        { Asset = "TraitReroll", Amount = 50 },
        { Asset = "Gem", Amount = 1000 },
        { Asset = "CidTitle", Amount = 1 }
    },

    Objectives = {
        ObtainCid = {
            Type = "OwnAsset",
            Description = `Obtain {CidName}`,
            AssetType = "Unit",
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "Asset", Value = "Cid" }
            }
        }
    }
}

Category.Quests.CidTrial = {
    DisplayName = `Complete the {CidTrialName} trial.`,
    Description = `Beat the {CidTrialName}.`,
    LayoutOrder = 2,
    Rewards = {
        { Asset = "CandyCorn", Amount = 250 },
        { Asset = "TraitReroll", Amount = 75 },
        { Asset = "Gem", Amount = 1500 }
    },

    Objectives = {
        FinishMap = {
            Type = "FinishMap",
            Description = `Beat the {CidTrialName}`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                { CheckType = "Equals", ValueName = "Gamemode", Value = "Trial" },
                { CheckType = "Equals", ValueName = "TrialUnit", Value = "Cid" }
            }
        }
    }
}

Category.Quests.CidNukeCthulhu = {
    DisplayName = `Defeat The Ancient One with {CidName}'s Nuke`,
    Description = `Kill The Ancient One boss using {CidName}'s nuke.`,
    LayoutOrder = 3,
    Rewards = {
        { Asset = "CandyCorn", Amount = 500 },
        { Asset = "TraitReroll", Amount = 100 },
        { Asset = "Gem", Amount = 2500 }
    },

    Objectives = {
        CidNukeCthulhu = {
            Type = "CidNukeCthulhu",
            Description = `Kill The Ancient One boss using {CidName}'s nuke`,
            Goal = 1
        }
    }
}

return Category
