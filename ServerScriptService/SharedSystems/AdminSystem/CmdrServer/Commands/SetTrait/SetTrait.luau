return {
    Name = "SetTrait",
    Aliases = { "SetTrait" },
    Description = "Sets ALL of the specified units' traits",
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
        }
    }
}
