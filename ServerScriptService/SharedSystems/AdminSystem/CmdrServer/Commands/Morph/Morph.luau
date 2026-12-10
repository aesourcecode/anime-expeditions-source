return {
    Name = "Morph",
    Aliases = { "Morph" },
    Description = "Morph yourself into another player's avatar",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Target",
            Description = "Player to morph"
        },
        {
            Type = "userId",
            Name = "Appearance",
            Description = "Player to copy"
        }
    }
}
