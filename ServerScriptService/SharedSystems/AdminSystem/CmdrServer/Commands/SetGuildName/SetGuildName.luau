return {
    Name = "SetGuildName",
    Aliases = { "SetGuildName" },
    Description = "Set Guild Name",
    Group = "Custom",
    Args = {
        {
            Type = "string",
            Name = "Guild Name",
            Description = "The guild's current name"
        },

        {
            Type = "string",
            Name = "New Name",
            Description = "The new guild name"
        }
    }
}
