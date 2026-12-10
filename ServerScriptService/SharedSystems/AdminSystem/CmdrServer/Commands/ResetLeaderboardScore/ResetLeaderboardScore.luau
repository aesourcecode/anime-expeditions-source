return {
    Name = "ResetLeaderboardScore",
    Aliases = { "ResetLeaderboardScore" },
    Description = "Reset Leaderboard Scores",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Player"
        },

        {
            Type = "leaderboardName",
            Name = "Leaderboard"
        },

        {
            Type = "userId",
            Name = "UserId"
        },

        {
            Type = "number",
            Name = "Value"
        }
    }
}
