local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)

return function(assetName: string, ...)
    return AssetLoader:GetAssetModel(assetName, ...)
end
