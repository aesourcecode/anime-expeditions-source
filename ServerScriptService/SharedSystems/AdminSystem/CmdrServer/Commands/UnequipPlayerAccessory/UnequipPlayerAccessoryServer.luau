local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, player, assetName, ...)
    local _allowedAssets = Information:GetAllowedAssets(player, "Accessory", assetName ~= "All")

    local playerClass = PlayerClasses[player]
    local allAccessories = playerClass:Get({ "AccessoryData" }) or {}
    for uid, v in allAccessories do
        if v.Asset == assetName then
            return playerClass:UnequipPlayerAccessory(uid)
        end
    end
    -- EquipPlayerAccessory

    return `Failed to add {assetName}`
end
