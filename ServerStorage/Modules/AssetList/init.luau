local AssetList = {}
AssetList.List = {}

function AssetList:GetAssetIdFromName(assetName: string): number?
    for assetType, assetIds in AssetList.List do
        if assetIds[assetName] then
            return assetIds[assetName]
        end
    end
end

function AssetList:GetAssetNameFromId(assetId: number): string?
    for assetType, assetIds in AssetList.List do
        for name, id in assetIds do
            if id == assetId then
                return name
            end
        end
    end
end

for _, child in script:GetChildren() do
    local success, result = pcall(require, child)
    if not success then
        warn(result)
        continue
    end
    AssetList.List[child.Name] = result
end

return AssetList
