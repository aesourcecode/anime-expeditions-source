return {
    Name = "SetHeat",
    Aliases = { "SetHeat", "heat" },
    Description = "Sets Soul Furnace HeatLevel for the match the player is in. Clears the current heat bar fill.",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player"
        },
        {
            Type = "integer",
            Name = "HeatLevel",
            Description = "Filled heat bars (0+)."
        }
    }
}
