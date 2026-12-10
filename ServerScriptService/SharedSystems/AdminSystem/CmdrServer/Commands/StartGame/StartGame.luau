return {
    Name = "StartGame",
    Aliases = { "StartGame" },
    Description = "Start a game with the specified parameters, and ends any existing game.",
    Group = "Custom",
    Args = {
        {
            Type = "players",
            Name = "Players"
        },

        {
            Type = "gamemode",
            Name = "Gamemode"
        },

        {
            Type = "gameMap",
            Name = "Map Name"
        },

        {
            Type = "integer",
            Name = "Act",
            Optional = true
        },

        {
            Type = "gameDifficulty",
            Name = "Difficulty",
            Optional = true
        }

        -- { Type = "tournament", Name = "TournamentId", Optional = true, },
    }
}
