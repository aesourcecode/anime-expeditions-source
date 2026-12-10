local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(context, userId, assetName, ...)
    local allowedAssets = Information:GetAllowedAssets(nil, "Product", true)
    if allowedAssets[assetName] then
        Nodes.SEND_OFFLINE_PRODUCT:FireSelf(userId, assetName)
        return `Successfully added {assetName}`
    end
    return `Failed to add {assetName}`
end
