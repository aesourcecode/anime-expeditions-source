local Category = {}

Category.CategoryInfo = {
    DisplayName = "Release Tournament",
    RequiredEvent = "ReleaseTournament",
    HideFromMenu = true
}

Category.Quests = {
    Participate = {
        DisplayName = "Tournament Participation",
        Description = "Receive a free limited unit as a participation reward!",

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Participate in the Release $Tournament $Goal time!",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Tournament" },
                    { CheckType = "Equals", ValueName = "TournamentId", Value = "Release" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Tournament" }
        },

        Rewards = {
            { Asset = "Sugar", Data = { Shiny = false } }
        }
    }
}

return Category
