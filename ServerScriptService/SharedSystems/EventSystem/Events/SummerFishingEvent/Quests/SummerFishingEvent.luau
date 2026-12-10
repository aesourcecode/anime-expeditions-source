local Category = {}

Category.CategoryInfo = {
    DisplayName = "Summer Fishing",
    RequiredEvent = "SummerFishingEvent",
    HideFromMenu = true
}

Category.Quests = {}

local goals = { 10, 25, 50 }
local rewards = { 500, 1500, 2500 }

for index, goal in goals do
    Category.Quests[`Catch{goal}`] = {
        DisplayName = `Catch {goal} Fish`,
        LayoutOrder = 100 + goal,

        Rewards = {
            { Asset = "SummerCurrency", Amount = rewards[index] }
        },

        Objectives = {
            CatchFish = {
                Type = "CatchFish",
                Description = `Successfully catch {goal} fish.`,
                Goal = goal,

                Conditions = {
                    { CheckType = "Equals", Value = "Fish", ValueName = "SubType" }
                }
            }
        }
    }
end

Category.Quests.CompleteFishIndex = {
    DisplayName = `Complete The Fishing Index`,
    LayoutOrder = 1000,

    Rewards = {
        { Asset = "SummerCurrency", Amount = 10_000 }
    },

    Objectives = {
        IndexData = {
            Type = "IndexData",
            Description = "Fish up all $Goal fish.",

            Goal = 18,
            IndexType = "Fish",

            LockOnComplete = true,

            Conditions = {
                { CheckType = "Equals", ValueName = "Obtained", Value = true }
            }
        }
    }
}

-- "NormalRod", "RecyclingRod", "LuckyRod", "AutoRod", "AdvancedRod"
Category.Quests.CollectRods = {
    DisplayName = `Collect every obtainable Fishing Rod`,
    LayoutOrder = 1001,

    Rewards = {
        { Asset = "SummerCurrency", Amount = 10_000 }
    },

    Objectives = {
        OwnAsset = {
            Type = "OwnAsset",
            Description = "Own all $Goal Fishing Rods.",

            Goal = 5,
            AssetType = "FishingRod",
            CountMode = "Unique",
            UniqueField = "Asset",

            LockOnComplete = true
        }
    }
}

return Category
