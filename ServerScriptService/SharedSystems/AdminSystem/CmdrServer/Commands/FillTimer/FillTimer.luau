return {
    Name = "FillTimer",
    Aliases = { "FillTimer" },
    Description = "Fill timer of selected units.",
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
