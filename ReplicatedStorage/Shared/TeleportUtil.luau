local TeleportService = game:GetService("TeleportService")

local TeleportUtil = {}

local ATTEMPT_LIMIT = 5
local RETRY_DELAY = 1
local FLOOD_DELAY = 15

-- hacky solution because there isn't a teleport failure callback in the api due to the
-- reliance on SafeTeleport() yielding.
local function GetRetryDelay(errorResult: any): number?
    local message = string.lower(tostring(errorResult))
    if string.find(message, "flood", 1, true) then
        return FLOOD_DELAY
    end
    return RETRY_DELAY
end

function TeleportUtil:SafeTeleport(placeId: number, players: { Player }, teleportOptions: TeleportOptions)
    local attemptIndex = 0
    local success, result -- define pcall results outside of loop so results can be reported later on

    repeat
        success, result = pcall(function()
            return TeleportService:TeleportAsync(placeId, players, teleportOptions) -- teleport the user in a protected call to prevent erroring
        end)
        attemptIndex += 1
        if not success then
            warn(result)
            local retryDelay = GetRetryDelay(result)
            if retryDelay == FLOOD_DELAY then --flood will count as a little over twice as much attempts
                attemptIndex += 1.5 -- because flood is soo much longer, lets not make this function yield EVEN longer
            end
            if not retryDelay then
                break
            end
            task.wait(retryDelay)
        end
    until success or attemptIndex >= ATTEMPT_LIMIT -- stop trying to teleport if call was successful, or if retry limit has been reached

    if not success then
        warn(result) -- print the failure reason to output
    end

    return success, result
end

function TeleportUtil:Teleport(
    players: Player | { Player },
    placeName: string | number,
    teleportData: {}?,
    reserveServer: boolean?
)
    task.spawn(function()
        local teleportedPlayers = typeof(players) == "Instance" and { players } or players
        local teleportOptions = Instance.new("TeleportOptions")
        teleportOptions.ShouldReserveServer = reserveServer or false
        teleportOptions:SetTeleportData(teleportData or {})
        self:SafeTeleport(placeName, teleportedPlayers, teleportOptions)
    end)
end

return TeleportUtil
