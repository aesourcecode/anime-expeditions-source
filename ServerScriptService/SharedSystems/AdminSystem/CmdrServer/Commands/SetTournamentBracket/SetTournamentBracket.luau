return {
    Name = "SetTournamentBracket",
    Aliases = { "SetTournamentBracket" },
    Description = "Set Tournament Bracket",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Player"
        },

        {
            Type = "tournament",
            Name = "TournamentId"
        },

        {
            Type = "string",
            Name = "BracketName"
        }
    }
}
