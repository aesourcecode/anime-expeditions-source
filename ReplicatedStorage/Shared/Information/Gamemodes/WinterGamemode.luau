local RunService = game:GetService("RunService")

-- Not released yet: only Studio sessions of the testing place can queue it
local function verifyAccess()
    if game.PlaceId == 130969270913495 and RunService:IsStudio() then
        return true
    end
    return false, "Winter is not open yet."
end

return {
    ClientCanCreateQueue = true,
    MatchmakingEnabled = true,
    NextAllowed = false,
    MapLocked = true,
    RequireOwnMapData = true,
    QueueDurationBeforeDestroy = 60,
    MaxPlayers = 4,
    RequiredMapType = "WinterGamemode",
    VerifyAccess = verifyAccess,
    Config = {
        MapName = "WinterGamemode",
        Difficulty = "Normal"
    }
}
