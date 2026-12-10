local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local TeleportUtils = require(ReplicatedStorage.Shared.TeleportUtil)
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, playerId)
    local success, isOnline, _, placeId, jobId = pcall(function()
        return TeleportService:GetPlayerPlaceInstanceAsync(playerId)
    end)

    if success then
        if not isOnline then
            return "Player is offline."
        end
        if placeId ~= game.PlaceId then
            return "Player is not in this place."
        end
    end

    local respond = Nodes.GET_OTHER_PLAYER_GAME_DATA:InvokeSelf(context.Executor, playerId, true)
    if not respond then
        return "Unable to fetch other player game data"
    end

    local accessCode = respond.AccessCode
    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ReservedServerAccessCode = accessCode
    teleportOptions:SetTeleportData({
        FromPrivateServer = respond.FromPrivateServer,
        AccessCode = accessCode,
        ServerId = respond.ServerId,
        JoinedFriend = true
    })

    local success, result = TeleportUtils:SafeTeleport(game.PlaceId, { context.Executor }, teleportOptions)
    if not success then
        return result
    end
end
