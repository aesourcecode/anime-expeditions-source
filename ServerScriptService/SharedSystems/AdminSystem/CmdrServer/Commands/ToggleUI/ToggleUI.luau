return {
    Name = "ToggleUI",
    Aliases = { "ToggleUI", "ToggleGUI", "DisableGUI", "EnableGUI" },
    Description = "Toggle UI Element",
    Group = "Custom",
    Args = {
        {
            Type = "guitypes",
            Name = "UI elements"
        },

        {
            Type = "boolean",
            Name = "State",
            Optional = true
        },

        {
            Type = "boolean",
            Name = "Keep state",
            Description = "Forces the GUI element to stay enabled or disabled based on the state argument, even if its state is changed elsewhere",
            Optional = true
        }
    }
}
