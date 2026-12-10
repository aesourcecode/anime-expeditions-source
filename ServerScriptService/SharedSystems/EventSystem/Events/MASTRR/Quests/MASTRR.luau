local Category = {}

Category.CategoryInfo = {
    DisplayName = "M.A.S.T.R.R.",
    RequiredEvent = "MASTRR",
    HideFromMenu = true
}

Category.Quests = {}

Category.Quests.Quest_Gohan = {
    DisplayName = "M.A.S.T.R.R.: Beyond Pain",
    Special = true,

    Objectives = {
        DefeatExpeditionBoss = {
            Type = "DefeatExpeditionBoss",
            Description = "Defeat a Boss Node on the M.A.S.T.R.R. Payload Gamemode",
            Goal = 1,
            Conditions = {
                -- {CheckType = "Equals", Value = true, ValueName = "MASTRR"},
                { CheckType = "Equals", Value = "MASTRR", ValueName = "Event" }
            }
        }
    },

    Rewards = {
        { Asset = "GohanMangaSkin", Amount = 1 },
        { Asset = "EventCoin", Amount = 100 },
        { Asset = "ExpeditionCoin", Amount = 200 }
    }
}

return Category
