return {
    Name = "AddSouls",
    Aliases = { "AddSouls", "souls" },
    Description = "Adds spendable souls to a player's Soul Furnace wallet. Heat is not affected.",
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
