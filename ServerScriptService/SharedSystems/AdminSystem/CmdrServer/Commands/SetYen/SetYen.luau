return {
    Name = "SetYen",
    Aliases = { "SetYen" },
    Description = "Sets your current game's yen.",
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
