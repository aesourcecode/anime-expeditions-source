return {
    Name = "SetGuildRenameLocked",
    Aliases = { "SetGuildRenameLocked" },
    Description = "Set Guild Rename Locked",
    Group = "Custom",
    Args = {
        {
            Type = "string",
            Name = "Guild Name",
            Description = "The guild's current name"
        },

        {
            Type = "boolean",
            Name = "Locked",
            Description = "Toggle guild renaming ability"
        }
    }
}
