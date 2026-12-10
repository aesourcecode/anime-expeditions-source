return {
    Name = "RemoveItem",
    Aliases = { "RemoveItem" },
    Description = "Remove Item",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "item",
            Name = "Item Name"
        },

        {
            Type = "integer",
            Name = "Amount"
        }
    }
}
