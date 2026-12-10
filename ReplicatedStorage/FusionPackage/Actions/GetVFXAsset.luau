local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)

return function(assetName: string, skillName: string)
    return AssetLoader:GetVFXAsset(assetName, skillName)
end
