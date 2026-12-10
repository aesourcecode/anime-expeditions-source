return {
    Name = "ResetTutorialData",
    Aliases = { "ResetTutorialData" },
    Description = "Reset Tutorial Data",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Optional = true
        },
        {
            Type = "string",
            Name = "Prompt Name",
            Optional = true
        }
    }
}
