local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

-- Open while the HalloweenEvent event is active (same check as Party.CanAccessEvent).
-- Testing Studio sessions keep access at any time.
local function verifyAccess()
    if game.PlaceId == 130969270913495 and RunService:IsStudio() then
        return true
    end

    local event = RunService:IsServer() and Nodes.EVENT_GET:InvokeSelf("HalloweenEvent")
    if event and event:GetActive() then
        return true
    end
    local displayName = event and event.EventInfo.DisplayName or "Halloween Event"
    return false, `Soul Furnace is only open during the {displayName}.`
end

return {
    EventId = "HalloweenEvent",
    ClientCanCreateQueue = true,
    MatchmakingEnabled = true,
    NextAllowed = false,
    MapLocked = true,
    RequireOwnMapData = true,
    ExclusiveEnemyDrops = true,
    QueueDurationBeforeDestroy = 60,
    MaxPlayers = 4,
    RequiredMapType = "SoulFurnace",
    VerifyAccess = verifyAccess,
    Config = {
        MapName = "SoulFurnace",
        Difficulty = "Hard"
    }
}
