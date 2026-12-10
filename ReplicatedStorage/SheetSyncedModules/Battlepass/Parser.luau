local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(data: { [string]: {} })
    local info = {}
    local currentSeason, currentTier = 1, 1

    for _, tierInfo in data do
        if tierInfo.Season then
            currentSeason, currentTier = tierInfo.Season, 1
        end

        local seasonName = if tonumber(currentSeason) then `Season{currentSeason}` else currentSeason
        local seasonInfo = info[seasonName]
        if not seasonInfo then
            seasonInfo = {
                DisplayName = `Season {currentSeason}`,
                Update = tierInfo.Update,
                EXP = tierInfo.EXP,
                Rewards = {}
            }
            info[seasonName] = seasonInfo
        end

        local freeReward = { Asset = tierInfo["Free Reward"], Amount = tierInfo["Free Amount"] }
        local premiumReward = { Asset = tierInfo["Premium Reward"], Amount = tierInfo["Premium Amount"] }
        local skipProducts = tierInfo["Skip Products"]
        local premiumProduct = tierInfo["Premium Product"]

        if premiumProduct then
            seasonInfo.PremiumProduct = premiumProduct
        end
        if skipProducts then
            if type(skipProducts) ~= "table" then
                skipProducts = { skipProducts }
            end
            seasonInfo.SkipProducts = skipProducts
        end

        if tierInfo["Premium Shiny"] then
            premiumReward.Data = { Shiny = true }
        end
        seasonInfo.Rewards[currentTier] = {
            Free = freeReward,
            Premium = premiumReward
        }
        if tierInfo["Season Gradient"] then
            seasonInfo.Gradient = Information:ParseSheetGradient(tierInfo["Season Gradient"])
        end
        if tierInfo["Display Name"] and tierInfo["Display Name"] ~= "" then
            seasonInfo.DisplayName = tierInfo["Display Name"]
        end

        currentTier += 1
    end
    return info
end
