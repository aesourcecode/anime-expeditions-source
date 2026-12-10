return {
    Name = "SetPity",
    Aliases = { "SetPity" },
    Description = "Sets ALL of the specified units' trait pity",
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
            Type = "trait",
            Name = "Trait"
        },

        {
            Type = "integer",
            Name = "pity"
        }
    }
}
