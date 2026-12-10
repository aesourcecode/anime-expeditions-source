return {
    Name = "ResetFirstMatchGuide",
    Aliases = { "ReplayFirstMatchGuide" },
    Description = "Re-enable the first match guide; start a lesson immediately during a match.",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Defaults to yourself.",
            Optional = true
        }
    }
}
