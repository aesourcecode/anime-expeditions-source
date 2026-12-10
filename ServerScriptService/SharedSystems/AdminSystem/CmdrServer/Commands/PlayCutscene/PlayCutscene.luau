return {
    Name = "PlayCutscene",
    Aliases = { "PlayCutscene" },
    Description = "Play Cutscene",
    Group = "Custom",
    Args = {
        {
            Type = "cutscene",
            Name = "Cutscene Id"
        },
        {
            Type = "boolean",
            Name = "Hide Gui",
            Optional = true
        }
    }
}
