return {
    Name = "AddYen",
    Aliases = { "AddYen" },
    Description = "Adds to your current game's yen.",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player"
        },

        {
            Type = "integer",
            Name = "Amount"
        }
    }
}
