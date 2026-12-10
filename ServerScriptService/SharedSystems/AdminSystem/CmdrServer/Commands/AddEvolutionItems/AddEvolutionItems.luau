return {
    Name = "AddEvolutionItems",
    Aliases = { "AddEvolutionItems" },
    Description = "Add Evolution Items",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "evolvableunit",
            Name = "Unit Name"
        }
    }
}
