return {
    Name = "SetMapCompletion",
    Aliases = { "SetMapCompletion" },
    Description = "Set Map Completion",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "gameMap",
            Name = "Map Name"
        },

        {
            Type = "gamemode",
            Name = "Gamemode",
            Optional = true
        },

        {
            Type = "actname",
            Name = "Act Name",
            Optional = true
        },

        {
            Type = "gameDifficulty",
            Name = "Difficulty",
            Optional = true
        },

        {
            Type = "integer",
            Name = "Clear Time",
            Optional = true
        },

        {
            Type = "integer",
            Name = "Max Wave",
            Optional = true
        }
    }
}
