return {
    Name = "AddPlayerExp",
    Aliases = { "AddPlayerExp" },
    Description = "Set Player Exp",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Player"
        },

        {
            Type = "integer",
            Name = "Exp"
        }
    }
}
