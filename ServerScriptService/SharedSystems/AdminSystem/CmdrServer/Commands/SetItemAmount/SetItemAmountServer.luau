local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

local function setAssetAmount(userId: number, assetName: string, amount: number)
    if amount > 0 then
        Nodes.SEND_DATA_MESSAGE:FireSelf(tostring(userId), {
            Type = "SetPlayerData",
            Paths = {
                { { "ItemData", assetName, "Amount" }, amount }
            }
        })
    else
        Nodes.SEND_DATA_MESSAGE:FireSelf(tostring(userId), {
            Type = "SetPlayerData",
            Paths = {
                { { "ItemData", assetName }, nil }
            }
        })
    end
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
        setAssetAmount(player, assetName, amount)
        return `Successfully set amount to {amount}x {assetName}`
    end
    return `Failed to set {assetName} amount`
end
