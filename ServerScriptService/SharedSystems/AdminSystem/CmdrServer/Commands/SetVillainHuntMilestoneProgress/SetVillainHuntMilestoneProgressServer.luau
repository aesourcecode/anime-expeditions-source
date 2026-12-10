local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))
local Information = require(ReplicatedStorage.Shared.Information)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, player, progress, clearClaimed)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Could not find playerclass"
    end

    if not Utils:VerifyNumber(progress) then
        return "Could not verify progress number"
    end

    playerClass:ReconcileSet({ "EventData", "VillainHunt", "TotalClears" }, progress)

    if clearClaimed == true then
        local eventInfo = Information.Events["VillainHunt"]
        if eventInfo then
            for milestone, rewards in eventInfo.Milestones do
                local key = tostring(milestone)
                playerClass:ReconcileSet({ "EventData", "VillainHunt", "ClaimedMilestones", key }, nil)
            end
        end
    end

    return "success"
end
