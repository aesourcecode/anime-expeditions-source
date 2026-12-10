local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Information = require(ReplicatedStorage.Shared.Information)

local function addAsset(player: Player, assetName: string)
    local playerClass = PlayerClasses[player]
    playerClass:AddFishingRod(assetName, {
        Source = "Command"
    })
    playerClass:RefreshQuestStateObjective("OwnAsset")
end

return function(context, player, assetName, ...)
    local allowedAssets = Information:GetAllowedAssets(player, "FishingRod", assetName ~= "All")
    if string.match(assetName, "^Update(%d+)$") then
        local requiredUpdate = tonumber(string.match(assetName, "^Update(%d+)$"))
        if not requiredUpdate then
            return "Invalid update format"
        end
        for assetName in allowedAssets do
            local assetInfo = Information.Units[assetName]
            if not assetInfo then
                continue
            end
            if assetInfo.Update ~= requiredUpdate then
                continue
            end
            addAsset(player, assetName, ...)
        end
        return `Successfully added {assetName}`
    elseif assetName == "All" or assetName == "AllHidden" then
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
