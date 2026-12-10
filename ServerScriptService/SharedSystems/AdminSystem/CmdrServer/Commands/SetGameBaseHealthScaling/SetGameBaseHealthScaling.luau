return {
    Name = "SetGameBaseHealthScaling",
    Aliases = { "SetGameBaseHealthScaling" },
    Description = "Set Game Health Scaling",
    Group = "Custom",
    Args = {
        {
            Type = "string",
            Name = "Health Values",
            Description = "type numbers like how it is on sheet; ex: 125,30,45,50,55,80"
        }
    }
}
