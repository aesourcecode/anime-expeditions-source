return {
    Name = "StunUnit",
    Aliases = { "StunUnit" },
    Description = "Stun selected unit.",
    Group = "Custom",
    Args = {
        {
            Type = "unit",
            Name = "Unit Name",
            Description = "Targets all units with the specified name"
        },

        {
            Type = "integer",
            Name = "Duration"
        }
    }
}
