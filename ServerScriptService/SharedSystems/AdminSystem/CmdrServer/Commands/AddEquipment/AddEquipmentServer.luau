local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function addAsset(player: Player, assetName: string, equipmentQuality)
    local playerClass = PlayerClasses[player]
    playerClass:AddEquipment(assetName, equipmentQuality, nil, true)
end

return function(context, player, assetName, ...)
    local allowedAssets = Information:GetAllowedAssets(player, "Equipment", assetName ~= "All")
    if assetName == "All" or assetName == "AllHidden" then
        for assetName in allowedAssets do
            addAsset(player, assetName, ...)
        end
        return `Successfully added {assetName}`
    elseif allowedAssets[assetName] then
        addAsset(player, assetName, ...)
        return `Successfully added {assetName}`
    end
    return `Failed to add {assetName}`
end
