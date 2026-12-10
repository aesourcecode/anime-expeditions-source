local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, player, rodName)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Failed to get player class"
    end

    if not playerClass:HasFishingRod(rodName) then
        return "Player does not have this rod"
    end

    local rodId
    for id, data in playerClass.Replica.Data.FishingRodData or {} do
        if data.Asset == rodName then
            rodId = id
            break
        end
    end

    local success = playerClass:EquipFishingRod(rodId)
    if not success then
        return "Failed to equip rod"
    end
    return "success"
end
