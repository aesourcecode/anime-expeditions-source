local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Utils = require(ReplicatedStorage.Shared.Utils)

return function(context, player, amount)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return `Player is not loaded in the game`
    end

    if not Utils:VerifyNumber(amount) then
        return `invalid number`
    end

    local currentStat = playerClass:Get({ "Stats", "FishItemsUsed" }) or 0
    local delta = amount - currentStat

    playerClass:IncrementFishItemsUsed(delta)

    return `success`
end
