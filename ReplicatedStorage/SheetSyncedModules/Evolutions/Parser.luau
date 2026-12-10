local function addEntry(unitName, info, newInfo)
    local evoRecipe = info[unitName]
    if not evoRecipe then
        evoRecipe = {
            Requirements = {}
        }
        info[unitName] = evoRecipe
    end

    local requirement = newInfo.Requirement
    if not requirement then
        return
    end

    table.insert(evoRecipe.Requirements, {
        Asset = requirement,
        Amount = newInfo.Amount or 1
    })
end

return function(data: { [string]: {} })
    local info = {}
    local lastUnit

    for _, newInfo in data do
        local evoUnitName = newInfo["Unit Name"]
        if not evoUnitName then
            evoUnitName = lastUnit
        end
        if evoUnitName then
            addEntry(evoUnitName, info, newInfo)
            lastUnit = evoUnitName
        end
    end

    return info
end
