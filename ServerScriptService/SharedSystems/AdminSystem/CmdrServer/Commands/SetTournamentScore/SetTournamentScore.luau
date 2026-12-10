return {
    Name = "SetTournamentScore",
    Aliases = { "SetTournamentScore" },
    Description = "Set Tournament Score",
    Group = "Custom",

    Args = {
        {
            Type = "userId",
            Name = "User Id"
        },

        {
            Type = "tournament",
            Name = "TournamentId"
        },

        {
            Type = "number",
            Name = "Score"
        }
    }
}
