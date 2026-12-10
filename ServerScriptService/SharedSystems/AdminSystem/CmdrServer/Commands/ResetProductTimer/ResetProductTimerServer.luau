local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, userId, productKey: string)
    local playerClass = PlayerClasses[context.Executor]
    if not playerClass then
        return `Could not get your own player class to perform this`
    end

    local targetPlayer = Players:GetPlayerByUserId(userId)
    local resetProductKey = playerClass:GetProductKey(productKey)
    if targetPlayer then
        local targetPlayerClass = PlayerClasses[targetPlayer]
        if not targetPlayerClass then
            return `Could not get player class of the target that is in the game`
        end
        targetPlayerClass:ReconcileSet({ "Products", resetProductKey, "StartTime" }, nil)
    else
        Nodes.SEND_DATA_MESSAGE:FireSelf(tostring(userId), {
            Type = "SetPlayerData",
            Paths = {
                { { "Products", resetProductKey, "StartTime" }, nil }
            }
        })
    end

    return `success`
end
