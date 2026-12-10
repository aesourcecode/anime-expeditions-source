return {
    Name = "SetItemAmount",
    Aliases = { "SetItemAmount" },
    Description = "Set item amount for the target player",
    Group = "Custom",
    Args = {
        {
            Type = "userId",
            Name = "UserId",
            Description = "Target User Id"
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
