return {
    Name = "AddExpeditionHotbarItem",
    Aliases = { "AddExpeditionHotbarItem", "expedition" },
    Description = "Add an item to a player's expedition hotbar",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },
        {
            Type = "expeditionHotbarItem",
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
