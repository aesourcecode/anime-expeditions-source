local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function addAsset(player: Player, assetName: string, portalTier: number?)
    local playerClass = PlayerClasses[player]
    local baseTier = Information.Portals:GetPortalBaseTier(assetName)
    local portalTier = portalTier or baseTier
    playerClass:AddReward(assetName, 1, { Tier = math.max(portalTier, baseTier) })
end

return function(context, player, assetName, ...)
    local allowedAssets = Information:GetAllowedAssets(player, "Portal", assetName ~= "All")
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
