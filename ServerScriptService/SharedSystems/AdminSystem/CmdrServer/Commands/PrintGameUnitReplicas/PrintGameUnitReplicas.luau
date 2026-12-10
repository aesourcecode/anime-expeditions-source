return {
    Name = "PrintGameUnitReplicas",
    Aliases = { "PrintGameUnitReplicas", "PrintGameUnits", "PrintUnitReplicas" },
    Description = "Print Replica.Data for every placed game unit owned by a player",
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
