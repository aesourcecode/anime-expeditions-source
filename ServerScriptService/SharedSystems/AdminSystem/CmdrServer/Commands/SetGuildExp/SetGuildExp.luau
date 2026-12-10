return {
    Name = "SetGuildExp",
    Aliases = { "SetGuildExp" },
    Description = "Set Guild Exp",
    Group = "Custom",
    Args = {
        {
            Type = "string",
            Name = "Guild Name"
        },

        {
            Type = "number",
            Name = "Exp"
        }
    }
}
