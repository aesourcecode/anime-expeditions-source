local assetService = game:GetService("AssetService")
local assets = game.ServerStorage.Assets.UnitVisualEffects

local list = {}
local maxAttempts = 10

local assetList = assets:GetChildren()
local requiredProgress = #assetList
local progress = 0

for _, unit in assetList do
    task.spawn(function()
        local attempt = 0
        local success, result, assetId = pcall(function()
            return assetService:CreateAssetAsync(unit, Enum.AssetType.Model, {
                CreatorId = 35929511,
                CreatorType = Enum.AssetCreatorType.Group
            })
        end)

        while not success and attempt < maxAttempts do
            attempt += 1
            warn(`Unable to get {unit.Name}, retrying in {attempt}s!`)
            warn(result)
            task.wait(attempt)

            success, result, assetId = pcall(function()
                return assetService:CreateAssetAsync(unit, Enum.AssetType.Model, {
                    CreatorId = 35929511,
                    CreatorType = Enum.AssetCreatorType.Group
                })
            end)
        end

        progress += 1
        if not success then
            warn(result)
            list[unit.Name] = "ERROR!"
            return
        end

        list[unit.Name] = assetId
    end)
end

while progress < requiredProgress do
    task.wait()
end

print(list)
