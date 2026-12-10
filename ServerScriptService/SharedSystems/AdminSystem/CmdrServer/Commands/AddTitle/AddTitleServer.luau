local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function addAsset(player: Player, assetName: string, assetData: {}?)
    local playerClass = PlayerClasses[player]
    playerClass:AddReward(assetName, 1, assetData)
end

return function(context, player: Player, assetName: string, season: number?)
    local allowedAssets = Information:GetAllowedAssets(player, "Title", assetName ~= "All")
    if assetName == "All" or assetName == "AllHidden" then
        for assetName in allowedAssets do
            addAsset(player, assetName)
        end
        return `Successfully added {assetName}`
    elseif (season and Information:HasMinimumGroupRole(context.Executor, "Manager")) or allowedAssets[assetName] then
        local storyMaps = Information.Maps:GetOrderedMaps("Story")

        addAsset(player, assetName, {
            Season = 1,
            BracketName = "AAAA",
            Placement = math.random(1, 50),
            Percentile = math.random(),
            GlobalRank = math.random(1, 50),
            Map = storyMaps[math.random(1, #storyMaps)]
        })
        return `Successfully added {assetName}`
    end
    return `Failed to add {assetName}`
end
