return {
    Name = "ViewTowerOfGodData",
    Aliases = { "ViewTowerOfGodData", "ViewTowerData" },
    Description = "Print Tower of God season bracket data (HighestScore, ClaimedMilestones, full entry)",
    Group = "DefaultDebug",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to inspect",
            Optional = true
        },
        {
            Type = "string",
            Name = "Mode",
            Description = "Default or Traitless",
            Optional = true
        }
    }
}
