return {
    Name = "SummerAddHotbarItem",
    Aliases = { "SummerAddHotbarItem", "AddFishHotbarItem", "tidalfish" },
    Description = "Add a fish or hotbar item to a player's Tidal Siege hotbar",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },
        {
            Type = "summer2026HotbarItem",
            Name = "Item Name"
        },
        {
            Type = "integer",
            Name = "Amount",
            Optional = true
        },
        {
            Type = "trait",
            Name = "Trait",
            Description = "Only used for ExpeditionTome",
            Optional = true
        }
    }
}
