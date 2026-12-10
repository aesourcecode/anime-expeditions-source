return {
    Name = "ResetTournamentData",
    Aliases = { "ResetTournamentData" },
    Description = "Reset Tournament Data",
    Group = "Custom",

    Args = {
        {
            Type = "userId",
            Name = "User Id"
        },

        {
            Type = "tournament",
            Name = "TournamentId"
        }
    }
}
