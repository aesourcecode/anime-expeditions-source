--[[
Info.DisplayName = "Gem" Info.Description = "Valuable gems used to summon powerful
allies!"

Info.Type = "Item" Info.Rarity = "Mythic" Info.Icon = "rbxassetid://127345120309392"
Info.IconShine = "rbxassetid://116061710568937"
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionUtils = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Utils"))

return function(data: { [string]: {} })
    local info = {}
    local currentLootbox

    for _, entry in data do
        local assetName = entry["Internal Name"]
        if assetName then
            currentLootbox = assetName
        end

        local assetInfo = info[currentLootbox]
        if not assetInfo then
            assetInfo = {
                ChancesHidden = entry["Hide Chances"],
                DirectOpenDisabled = entry["Disable Direct Opening"],
                QuickOpenAllowed = entry["Allow Quick Open Menu"],
                InstantRedemption = entry["Instant Redemption"],
                Rewards = {}
            }
            info[currentLootbox] = assetInfo
        end

        local rewardAsset = entry["Reward Asset"]
        if rewardAsset then
            local amount = entry["Reward Amount"]
            local chance = entry["Chance"]
            local pity = entry["Pity"]

            if type(amount) == "string" then
                amount = tonumber(amount)
            elseif type(amount) == "table" then
                for key, value in amount do
                    amount[key] = tonumber(value)
                end
            elseif type(amount) ~= "number" then
                amount = nil
            end

            table.insert(assetInfo.Rewards, {
                Asset = rewardAsset,
                Amount = amount,
                Chance = FusionUtils.roundNumber(chance and chance * 100, 5),
                Pity = pity,
                DailyCap = entry["Daily Cap"],
                DailyCapReplacement = entry["Daily Cap Replacement"],
                IsSpecial = entry["Prize (Forces Reward Pop-Up)"]
            })
        end
    end
    return info
end
