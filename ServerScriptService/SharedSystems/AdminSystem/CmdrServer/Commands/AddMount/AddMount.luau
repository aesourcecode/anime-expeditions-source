return {
    Name = "AddMount",
    Aliases = { "AddMount" },
    Description = "Add Mount",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "mount",
            Name = "Mount Name",
            Description = "Mount to add"
        }
    }
}
