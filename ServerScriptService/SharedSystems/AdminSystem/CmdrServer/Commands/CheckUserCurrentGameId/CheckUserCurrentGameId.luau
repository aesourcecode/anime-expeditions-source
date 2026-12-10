return {
    Name = "CheckUserCurrentGameId",
    Aliases = { "CheckUserCurrentGameId" },
    Description = "Prints CurrentGameId for a player",
    Group = "DefaultDebug",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to inspect"
        }
    }
}
