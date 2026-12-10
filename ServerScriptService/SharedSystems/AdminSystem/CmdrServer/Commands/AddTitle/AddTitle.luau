return {
    Name = "AddTitle",
    Aliases = { "AddTitle" },
    Description = "Add Title",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "title",
            Name = "Title Name",
            Description = "Title to add"
        },

        {
            Type = "integer",
            Name = "Season",
            Description = "Title for a specific season?",
            Optional = true
        }
    }
}
