local infoKeys = {
    ["Internal Name"] = "Name",
    ["Display Name"] = "DisplayName",
    ["Internal Description"] = "Description",
    ["Icon"] = "Icon"
}

local function countDecimals(value: any): number
    local decimals = string.match(tostring(value), "%.(%d+)")
    return if decimals then #decimals else 0
end

return function(data: { [string]: {} })
    local output = {}

    for _, sheetInfo in data do
        local passiveName = sheetInfo["Internal Name"]
        if not passiveName then
            continue
        end

        local abilityInfo = {}
        output[passiveName] = abilityInfo

        for key, value in sheetInfo do
            local keyName = infoKeys[key]
            if not keyName then
                continue
            end

            if type(value) == "table" then
                value = table.concat(value, ", ")
            end
            if key == "Icon" and not string.find(value, "rbxassetid://") then
                value = "rbxassetid://" .. value
            end

            abilityInfo[keyName] = value
        end

        abilityInfo.Parameters = {}
        abilityInfo.Upgrade = sheetInfo.Upgrade or 0
        abilityInfo.AutoUseAllowed = sheetInfo.AutoUseAllowed or false
        abilityInfo.Cooldown = sheetInfo.Cooldown -- nil for dynamic cooldown
        abilityInfo.CooldownType = sheetInfo["CD Type"]
        local uses = tonumber(sheetInfo.Uses)
        if uses and uses >= 0 and uses < math.huge and uses % 1 == 0 then
            abilityInfo.Uses = uses
        elseif sheetInfo.Uses ~= nil then
            warn(`Invalid Uses for ability {passiveName}; starting with no uses`)
            abilityInfo.Uses = 0
        end

        local usesType = sheetInfo["Uses Type"]
        if usesType == "Local" or usesType == "PerPlayer" or usesType == "Global" then
            abilityInfo.UsesType = usesType
        else
            if usesType ~= nil then
                warn(`Invalid Uses Type {usesType} for ability {passiveName}; using Local`)
            end
            abilityInfo.UsesType = "Local"
        end

        -- Uses with no cooldown: a 0s one, so a blank Cooldown isn't read as a dynamic
        -- (endless) one
        if abilityInfo.Uses ~= nil and abilityInfo.Cooldown == nil then
            abilityInfo.Cooldown = 0
        end
        abilityInfo.Update = sheetInfo.Update
        abilityInfo.Theme = sheetInfo.Theme

        for index = 1, 10 do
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

            abilityInfo.Parameters[index] = {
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
        abilityInfo.Overrides = overrides
    end

    return output
end
