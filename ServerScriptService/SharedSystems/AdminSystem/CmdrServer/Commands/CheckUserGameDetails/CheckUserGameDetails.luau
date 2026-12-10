return {
    Name = "CheckUserGameDetails",
    Aliases = { "CheckUserGameDetails" },
    Description = "Prints InGame check details for a player",
    Group = "DefaultDebug",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to inspect"
        }
    }
}
