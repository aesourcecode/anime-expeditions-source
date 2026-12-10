return {
    Name = "SetUnitLevel",
    Aliases = { "SetUnitLevel" },
    Description = "Sets ALL of the specified units' level",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "unit",
            Name = "Unit Name"
        },

        {
            Type = "unitLevel",
            Name = "Level"
        }
    }
}
