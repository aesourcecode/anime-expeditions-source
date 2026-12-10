local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local sheetKeys = {
    ["Product Id"] = "ProductId",
    ["Gift Product Id"] = "GiftingProductId",
    ["Gifting Disabled"] = "GiftingDisabled",
    ["Tag"] = "Tag",
    ["Short Description"] = "ShortDescription",
    ["Purchase Limit"] = "MaxPurchases",
    ["Reset Key"] = "PurchaseResetKey",
    ["Amount"] = "RewardAmount",
    ["Raw Robux Value"] = "OriginalPrice",
    ["Timer"] = "Timer",
    ["Start Time"] = "StartTime",
    ["Timed On Join"] = "TimedOnJoin",
    ["PolicyChecks"] = "PolicyChecks",
    ["Feature Value"] = "ShowPriceValue"
}

return function(data: { [string]: {} })
    local productName
    local output = {}

    for _, sheetInfo in data do
        productName = sheetInfo["Internal Name"] or productName

        local productInfo = output[productName]
        if not productInfo then
            productInfo = { Asset = productName, PolicyChecks = {} }
            output[productName] = productInfo
        end

        for sheetKey, infoKey in sheetKeys do
            local parsedValue = Information:ParseSheetKey(sheetInfo, sheetKey)

            if parsedValue ~= nil then
                output[productName][infoKey] = parsedValue
            end
        end

        if typeof(productInfo.PolicyChecks) == "string" then
            productInfo.PolicyChecks = { productInfo.PolicyChecks }
        end

        local rewardAsset = sheetInfo["Asset"]
        local rewardAmount = sheetInfo["Amount"] or 1
        if not rewardAsset then
            continue
        end

        if not productInfo.Rewards then
            productInfo.Rewards = {}
        end

        table.insert(productInfo.Rewards, { Asset = rewardAsset, Amount = rewardAmount })
    end

    return output
end
