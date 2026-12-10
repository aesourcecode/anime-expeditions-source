local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function addAsset(player: Player, assetName: string, amount: number, ignoreInventoryLimit: boolean)
    local playerClass = PlayerClasses[player]
    local source = { SourceType = "Command" }
    playerClass:AddItem(assetName, amount, ignoreInventoryLimit, source)
    playerClass:RefreshQuestStateObjective("OwnAsset")
end

return function(context, player, assetName, ...)
    if assetName == "SpriteAll" then
        for assetName in Information.Items do
            if not string.find(assetName, "Sprite") then
                continue
            end
            addAsset(player, assetName, ...)
        end
        return `Successfully added {assetName}`
    end
    if assetName == "AOEColorAll" then
        for assetName in Information.Items do
            if not string.find(assetName, "AOEColor") then
                continue
            end
            addAsset(player, assetName, ...)
        end
        return `Successfully added {assetName}`
    end

    local allowedAssets = Information:GetAllowedAssets(player, "Item", assetName ~= "All")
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
