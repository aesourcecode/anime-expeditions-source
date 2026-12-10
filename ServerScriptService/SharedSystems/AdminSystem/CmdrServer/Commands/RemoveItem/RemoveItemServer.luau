local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function removeAsset(player: Player, assetName: string, amount: number)
    local playerClass = PlayerClasses[player]
    local source = { SourceType = "Command" }
    playerClass:RemoveItem(assetName, amount, source)
end

return function(context, player, assetName, amount: number)
    if assetName == "SpriteAll" then
        return `Not supported`
    end
    if assetName == "AOEColorAll" then
        return `Not supported`
    end

    local allowedAssets = Information:GetAllowedAssets(player, "Item", assetName ~= "All")
    if assetName == "All" or assetName == "AllHidden" then
        return `Not supported`
    elseif allowedAssets[assetName] then
        removeAsset(player, assetName, amount)
        return `Successfully removed {amount}x {assetName}`
    end
    return `Failed to add {assetName}`
end
