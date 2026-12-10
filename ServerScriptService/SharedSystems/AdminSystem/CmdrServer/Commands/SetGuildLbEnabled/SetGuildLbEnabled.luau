return {
    Name = "SetGuildLbEnabled",
    Aliases = { "SetGuildLbEnabled" },
    Description = "Set Guild Leaderboard Enabled",
    Group = "Custom",

    Args = {
        {
            Type = "string",
            Name = "GuildName"
        },

        {
            Type = "boolean",
            Name = "Enabled"
        }
    }
}
