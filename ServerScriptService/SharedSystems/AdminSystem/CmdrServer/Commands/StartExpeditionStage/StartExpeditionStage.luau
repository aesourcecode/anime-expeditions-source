return {
    Name = "StartExpeditionStage",
    Aliases = { "StartExpeditionStage", "ExpeditionStage" },
    Description = "Start a match as an expedition stage so that gamemode's skill tree binds",
    Group = "Custom",
    Args = {
        {
            Type = "players",
            Name = "Players"
        },
        {
            Type = "skillTree",
            Name = "StageType",
            Description = "Expedition stage / skill tree id (Story, Raid, Rift, BossRush, Portal)"
        },
        {
            Type = "gameMap",
            Name = "Map",
            Description = "Map override (optional). For Portal, must be in that portal's PossibleMaps",
            Optional = true
        },
        {
            Type = "portal",
            Name = "Portal",
            Description = "Portal asset when StageType is Portal (defaults to the first listed)",
            Optional = true
        },
        {
            Type = "integer",
            Name = "Stage",
            Description = "ExpeditionStage index stamped on the match (default 1)",
            Optional = true
        }
    }
}
