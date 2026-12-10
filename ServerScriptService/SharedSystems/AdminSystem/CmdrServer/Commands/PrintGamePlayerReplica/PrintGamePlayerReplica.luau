return {
    Name = "PrintGamePlayerReplica",
    Aliases = { "PrintGamePlayerReplica", "PrintGamePlayer", "PrintGameReplica" },
    Description = "Print GamePlayer Replica.Data for a player in a game",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to inspect",
            Optional = true
        }
    }
}
