return {
    Name = "CreateScreenCover",
    Aliases = { "CreateScreenCover" },
    Description = "Create Screen Cover",
    Group = "Custom",
    Args = {
        {
            Type = "number",
            Name = "Display Oder",
            Optional = true
        },
        {
            Type = "string",
            Name = "Hex Color",
            Optional = true
        }
    }
}
