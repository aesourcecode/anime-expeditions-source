return {
    Name = "ResetChallengeAttempts",
    Aliases = { "ResetChallengeAttempts" },
    Description = "Reset Challenge Attempts",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },
        {
            Type = "boolean",
            Name = "Reset Daily Limit",
            Description = "Reset daily attempt limit for regular challenges",
            Optional = true
        }
    }
}
