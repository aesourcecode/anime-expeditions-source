local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, player: Player?)
    local playerClass = PlayerClasses[player or context.Executor]
    if not playerClass then
        return
    end

    playerClass:TeleportCFrame(ReplicatedStorage.Assets.LobbyTeleportParts.Expedition.CFrame)
end
