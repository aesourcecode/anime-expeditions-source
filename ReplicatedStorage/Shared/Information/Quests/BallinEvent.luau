local Category = {}

Category.CategoryInfo = {
    DisplayName = "Ballin' Trial",
    RequiredEvent = script.Name,
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

Category.Quests["Quest1"] = {
    DisplayName = `Ballin' Trial`,
    Description = `Beat The Trial!`,
    Rewards = { { Asset = "EventCoin", Amount = 50 } },

    Objectives = {
        FinishMap = {
            Type = "FinishMap",
            Description = "Complete the Ballin' Trial",

            Goal = 1,

            Conditions = {
                { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                { CheckType = "Equals", ValueName = "Gamemode", Value = "Event" },
                { CheckType = "Equals", ValueName = "EventId", Value = "BallinEvent" }
            }
        }
    }
}

return Category
