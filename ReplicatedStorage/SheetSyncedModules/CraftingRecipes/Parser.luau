local function addRequirement(rowData, lastRequirements)
    local requirement = rowData.Requirement
    if not requirement then
        return
    end

    table.insert(lastRequirements, {
        Asset = requirement,
        Amount = tonumber(rowData["Requirement Amount"]) or 1
    })
end

return function(data: { [string]: {} })
    local lastRequirements
    local output = {}

    for _, rowData in data do
        local assetName = rowData["Item Name"]
        if assetName then
            local station = rowData["Crafting Station"] or "Crafting"
            local stationRecipes = output[station]

            if not stationRecipes then
                stationRecipes = {}
                output[station] = stationRecipes
            end

            local assetRecipes = stationRecipes[assetName]
            if not assetRecipes then
                assetRecipes = {}
                stationRecipes[assetName] = assetRecipes
            end

            local transferSource = rowData["Equipment Transfer Source"]
            lastRequirements = {}
            table.insert(assetRecipes, {
                Station = station,
                Amount = tonumber(rowData["Craft Amount"]) or 1,
                Requirements = lastRequirements,
                EquipmentTransfer = if transferSource then { SourceAsset = transferSource } else nil
            })
        end
        if lastRequirements then
            addRequirement(rowData, lastRequirements)
        end
    end

    return output
end
