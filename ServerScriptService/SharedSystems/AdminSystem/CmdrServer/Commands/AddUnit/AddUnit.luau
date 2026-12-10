return {
    Name = "AddUnit",
    Aliases = { "AddUnit" },
    Description = "Add Unit",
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
            Name = "Trait",
            Optional = true
        },

        {
            Type = "unitLevel",
            Name = "Level",
            Optional = true
        },

        {
            Type = "boolean",
            Name = "Shiny",
            Optional = true
        },

        {
            Type = "ascensionLevel",
            Name = "Ascension",
            Optional = true
        },

        {
            Type = "integer",
            Name = "StatPotential",
            Description = [[
            Z = 1
            SSS = 2
            SS = 3
            S = 4
            A+ = 5
            A = 6
            A- = 7
            B+ = 8
            B = 9
            B- = 10
            C+ = 11
            C = 12
            C- = 13
            F = 14
            ]],
            Optional = true
        }
    }
}
