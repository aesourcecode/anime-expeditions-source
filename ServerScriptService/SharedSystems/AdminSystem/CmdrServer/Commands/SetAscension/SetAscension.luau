return {
    Name = "SetAscension",
    Aliases = { "SetAscension" },
    Description = "Sets ALL of the specified units' ascension",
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
            Type = "ascensionLevel",
            Name = "Ascension Level"
        }
    }
}
