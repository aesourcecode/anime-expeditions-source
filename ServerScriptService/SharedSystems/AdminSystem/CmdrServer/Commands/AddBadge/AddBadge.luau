return {
    Name = "AddBadge",
    Aliases = { "AddBadge" },
    Description = "Add Badge",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "badge",
            Name = "Item Name"
        }
    }
}
