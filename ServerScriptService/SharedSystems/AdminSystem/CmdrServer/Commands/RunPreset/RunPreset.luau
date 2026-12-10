return {
    Name = "RunPreset",
    Aliases = { "RunPreset", "Preset" },
    Description = "Run a named preset (tutorial skip, level, units, skill tree, etc.)",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to load the preset onto"
        },
        {
            Type = "preset",
            Name = "Preset",
            Description = "Named preset (e.g. udi)"
        }
    }
}
