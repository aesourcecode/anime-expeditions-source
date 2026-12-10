return {
    Name = "SetGuildMotto",
    Aliases = { "SetGuildMotto" },
    Description = "Set Guild Motto",
    Group = "Custom",
    Args = {
        {
            Type = "string",
            Name = "Guild Name",
            Description = "The guild's current name"
        },

        {
            Type = "string",
            Name = "New Motto",
            Description = "The new guild motto"
        }
    }
}
