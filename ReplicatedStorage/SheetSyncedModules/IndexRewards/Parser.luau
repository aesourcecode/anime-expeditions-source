return function(data: { [string]: {} })
    local info = {}

    for _, value in data do
        local indexType = value.IndexType
        local asset = value.Asset
        local isShiny = tostring(value.IsShiny or false) -- cannot send boolean table indexes
        local isEvolved = tostring(value.IsEvolved or false)

        local typeRarities = info[indexType]
        if not typeRarities then
            typeRarities = {}
            info[indexType] = typeRarities
        end

        if not typeRarities[asset] then
            typeRarities[asset] = {}
        end
        if not typeRarities[asset][isShiny] then
            typeRarities[asset][isShiny] = {}
        end
        if not typeRarities[asset][isShiny][isEvolved] then
            typeRarities[asset][isShiny][isEvolved] = {}
        end

        table.insert(typeRarities[asset][isShiny][isEvolved], {
            Asset = value.Reward,
            Amount = value.Amount or 1
        })
    end
    return info
end
