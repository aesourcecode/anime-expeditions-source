return {
    Name = "ClaimTournamentMock",
    Aliases = { "ClaimTournamentMock" },
    Description = "Preview a tournament claim using raw stored data (BracketName/TeamKey/DataKey/HighestScore) pulled from a player's History entry. Read-only - never grants or persists anything, and doesn't require the player to be online.",
    Group = "Custom",
    Args = {
        {
            Type = "tournament",
            Name = "TournamentId",
            Description = "Which tournament to check (e.g. Solo, Release)"
        },
        {
            Type = "integer",
            Name = "Season",
            Description = "Season number this entry belongs to"
        },
        {
            Type = "string",
            Name = "BracketName",
            Description = "BracketName from the player's History/ActiveBrackets entry"
        },
        {
            Type = "string",
            Name = "TeamKey",
            Description = "TeamKey from the player's History/ActiveBrackets entry"
        },
        {
            Type = "string",
            Name = "DataKey",
            Description = "DataKey from the player's History/ActiveBrackets entry"
        },
        {
            Type = "integer",
            Name = "HighestScore",
            Description = "Optional: HighestScore from the entry, for testing HighestScore-tier rewards",
            Optional = true
        }
    }
}
