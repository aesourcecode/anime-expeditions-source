return {
    Name = "ResetTournamentScore",
    Aliases = { "ResetTournamentScore" },
    Description = "Reset a player's Tournament Score, whether they're online, in another server, or fully offline",
    Group = "Custom",

    Args = {
        {
            Type = "userId",
            Name = "Target"
        },

        {
            Type = "tournament",
            Name = "TournamentId"
        }
    }
}
