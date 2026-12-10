local infoKeys = {
    ["Internal Name"] = "Name",
    ["Display Name"] = "DisplayName",
    ["Internal Description"] = "Description"
}

local function countDecimals(value: any): number
    local decimals = string.match(tostring(value), "%.(%d+)")
    return if decimals then #decimals else 0
end

return function(data: { [string]: {} })
    local output = {}

    for index, sheetInfo in data do
        local passiveName = sheetInfo["Internal Name"]
        if not passiveName then
            continue
        end

        local passiveInfo = {}
        output[passiveName] = passiveInfo

        for key, value in sheetInfo do
            local keyName = infoKeys[key]
            if not keyName then
                continue
            end

            if type(value) == "table" then
                value = table.concat(value, ", ")
            end

            passiveInfo[keyName] = value
        end

        passiveInfo.LayoutOrder = index
        passiveInfo.Parameters = {}
        passiveInfo.Upgrade = sheetInfo.Upgrade or 0
        passiveInfo.Update = sheetInfo.Update
        passiveInfo.OnGameStart = sheetInfo["On Game Start"] == true

        for index = 1, 13 do
            local possibleValues = sheetInfo[`Value{index}`]
            if not possibleValues then
                break
            end

            if type(possibleValues) ~= "table" then
                possibleValues = { possibleValues, possibleValues }
            end

            local minValue, maxValue = tonumber(possibleValues[1]), tonumber(possibleValues[2])
            if not minValue or not maxValue then
                minValue, maxValue = 0, 0
            end

            passiveInfo.Parameters[index] = {
                Min = minValue,
                Max = maxValue,
                -- Rolls keep as many decimals as the sheet value was written with
                Decimals = math.max(countDecimals(possibleValues[1]), countDecimals(possibleValues[2]))
            }
        end

        local overrides = sheetInfo.Overrides
        if type(overrides) ~= "table" then
            overrides = { overrides }
        end
        passiveInfo.Overrides = overrides
    end

    return output
end
