return {
    Name = "SetWorthiness",
    Aliases = { "SetWorthiness" },
    Description = "Sets ALL of the specified units' worthiness",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "unit",
            Name = "Unit Name",
            Description = "Targets all units with the specified name"
        },

        {
            Type = "integer",
            Name = "worthiness"
        }
    }
}
