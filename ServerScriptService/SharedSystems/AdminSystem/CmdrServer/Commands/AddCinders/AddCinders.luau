return {
    Name = "AddCinders",
    Aliases = { "AddCinders" },
    Description = "Adds Cinders in the Winter match the player is in: to the team pool, or to the player when Cinders aren't shared.",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player"
        },
        {
            Type = "positiveInteger",
            Name = "Amount"
        }
    }
}
