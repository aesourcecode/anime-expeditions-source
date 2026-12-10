return {
    Name = "BuffGameUnit",
    Aliases = { "BuffGameUnit" },
    Description = "Buff Game Unit",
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
            Description = "Targets all placed units with the specified name"
        },

        {
            Type = "unitStatType",
            Name = "Stat Name"
        },

        {
            Type = "number",
            Name = "Buff Value"
        },

        {
            Type = "number",
            Name = "Buff Duration",
            Optional = true
        },

        {
            Type = "unitBuffType",
            Name = "Buff Type",
            Optional = true
        }
    }
}
