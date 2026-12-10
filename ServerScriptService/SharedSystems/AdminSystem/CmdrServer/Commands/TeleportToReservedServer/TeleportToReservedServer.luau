local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, playersToBring: { Player })
    local player: Player = context.Executor
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Unable to get player data!"
    end

    if not playersToBring or not next(playersToBring) then
        return "Must select at least 1 player to teleport"
    end

    local isTrusted = Information:IsTrusted(player) or Information:IsWikiTrusted(player)
    if (#playersToBring > 1 or not table.find(playersToBring, player)) and not isTrusted then
        return "Not allowed to teleport other players"
    end

    local success, reservedServer = pcall(function()
        return TeleportService:ReserveServerAsync(game.PlaceId)
    end)

    if not success then
        return "Unable to reserve server! Try again later!"
    end

    playerClass:PromptScreenTransition({ Duration = 30 })
    TeleportService:TeleportToPrivateServer(game.PlaceId, reservedServer, playersToBring)
    return "Teleporting..."
end
