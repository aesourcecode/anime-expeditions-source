return {
    Name = "AddItem",
    Aliases = { "AddItem" },
    Description = "Add Item",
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
            Name = "Amount",
            Optional = true
        },

        {
            Type = "boolean",
            Name = "IgnoreInventoryLimit",
            Optional = true
        }
    }
}
