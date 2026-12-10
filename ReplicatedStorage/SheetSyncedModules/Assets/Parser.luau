local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))
local AssetInfo = ServerStorage.AssetInfo

local sheetKeys = {
    ["Display Name"] = "DisplayName",
    ["Rarity"] = "Rarity",
    ["Asset Type"] = "Type",
    ["Sub Type"] = "SubType",
    ["Description"] = "Description",
    ["Icon Asset ID"] = "Icon",
    ["Shine"] = "IconShine",
    ["Limited"] = "Limited",
    ["Tradable"] = "Tradable",
    ["Unobtainable"] = "Unobtainable",
    ["Gradient Output"] = "Gradient",
    ["DeterministicId"] = "DeterministicId",
    ["Not Stackable"] = "NotStackable",
    ["Allowed Unit"] = "Unit",
    ["Update"] = "Update",
    ["Hidden"] = "Hidden",
    ["Tags"] = "Tags",
    ["Paid Random Reward"] = "PaidRandomReward"
}

local function getAssetInfo(assetName: string)
    local module = AssetInfo:FindFirstChild(assetName, true)
    if not module then
        return {}
    end

    local success, result = pcall(require, module)
    return success and result or {}
end

return function(rows: { [string]: {} })
    local output = {}

    for _, info in rows do
        local assetName = info["Internal Name"]
        if not assetName then
            continue
        end

        local assetInfo = getAssetInfo(assetName)
        output[assetName] = TableUtils.Merge(assetInfo, { Asset = assetName })

        for sheetKey, infoKey in sheetKeys do
            output[assetName][infoKey] = Information:ParseSheetKey(info, sheetKey)
        end
        -- An unchecked or cleared sheet value must remove any previous flag.
        output[assetName].PaidRandomReward = info["Paid Random Reward"] == true
    end

    return output
end
