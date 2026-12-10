return {
    Name = "RestartGame",
    Aliases = { "RestartGame" },
    Description = "Restart current game.",
    Group = "Custom",
    Args = {
        {
            Type = "boolean",
            Name = "Request",
            Optional = true
        }
    }
}
