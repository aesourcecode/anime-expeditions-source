local Rules = require(game:GetService("ReplicatedStorage").Shared.FourthGateRules)

return {
    ClientCanCreateQueue = true,
    MatchmakingEnabled = false,
    NextAllowed = true,
    MapLocked = true,
    RequireOwnMapData = true,
    ExclusiveEnemyDrops = true,
    QueueDurationBeforeDestroy = 60,
    MaxPlayers = 4,
    RequiredMapType = "FourthGate",
    VerifyAccess = Rules.VerifyAccess,
    Config = {
        MapName = Rules.MapName,
        ActName = "Act 1",
        Difficulty = "Hard"
    }
}
