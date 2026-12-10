return {
    Name = "SetStatPotential",
    Aliases = { "SetStatPotential" },
    Description = "Sets ALL of the specified units' stat potential",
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
            Type = "potentialStat",
            Name = "Stat"
        },

        {
            Type = "statPotentialGrade",
            Name = "Grade"
        },

        {
            Type = "statPotentialRange",
            Name = "Range",
            Optional = true
        }
    }
}
