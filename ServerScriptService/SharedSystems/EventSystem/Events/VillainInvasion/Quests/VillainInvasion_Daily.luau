local Category = {}

Category.CategoryInfo = {
    DisplayName = "Daily Villain Invasion",
    RequiredEvent = "VillainInvasion",
    BattlepassEXP = "VillainBattlepassEXP",
    LayoutOrder = -1,

    HideFromMenu = true,
    DataRequired = true,
    MaxQuests = 3,
    ResetTime = 60 * 60 * 24
}

Category.QuestRewards = {
    { Asset = "VillainCurrency", Amount = 500 },
    { Asset = "VillainBattlepassEXP", Amount = 500 }
}

Category.Quests = {
    FinishMap = {
        DisplayName = `Daily Conqueror`,
        Rewards = Category.QuestRewards,
        LayoutOrder = 1,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = `Complete $Goal $VillainInvasionVillainInvasion stage!`,
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "VillainInvasion" }
                }
            }
        }
    },
    ObtainAsset = {
        DisplayName = `Daily Collector`,
        Rewards = Category.QuestRewards,
        LayoutOrder = 2,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Collect $Goal $VillainCurrency",
                Goal = 1000,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "VillainCurrency" }
                }
            }
        }
    },
    Summon = {
        DisplayName = `Daily Summoner`,
        Rewards = Category.QuestRewards,
        LayoutOrder = 3,

        Objectives = {
            Summon = {
                Type = "Summon",
                Description = `Summon $Goal times on the $Banner_{Category.CategoryInfo.RequiredEvent}`,
                Goal = 10,

                Conditions = {
                    { CheckType = "Equals", ValueName = "BannerID", Value = Category.CategoryInfo.RequiredEvent }
                }
            }
        }
    }
}

return Category
