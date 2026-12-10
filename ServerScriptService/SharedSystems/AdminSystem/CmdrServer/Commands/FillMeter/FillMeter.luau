return {
    Name = "FillMeter",
    Aliases = { "FillMeter" },
    Description = "Fill meter of selected units.",
    Group = "Custom",
    Args = {
        {
            Type = "unit",
            Name = "Unit Name",
            Description = "Targets all units with the specified name"
        },

        {
            Type = "integer",
            Name = "Amount"
        }
    }
}
