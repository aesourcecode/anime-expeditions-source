--[[
Info.DisplayName = "Gem" Info.Description = "Valuable gems used to summon powerful
allies!"

Info.Type = "Item" Info.Rarity = "Mythic" Info.Icon = "rbxassetid://127345120309392"
Info.IconShine = "rbxassetid://116061710568937"
]]

return function(data: { [string]: {} })
    local output = {}

    for _, sheetInfo in data do
        local equipmentName = sheetInfo["Internal Name"]
        if not equipmentName then
            continue
        end

        local equipmentInfo = {}
        output[equipmentName] = equipmentInfo

        equipmentInfo.Update = sheetInfo.Update
        equipmentInfo.Unit = sheetInfo["Equippable on"]
        equipmentInfo.Stats = {}
        equipmentInfo.Passives = {}
        equipmentInfo.Abilities = {}

        for index = 1, 10 do
            local statKey, valueKey = `Stat{index}`, `Value{index}`
            local possibleStats, possibleValues = sheetInfo[statKey], sheetInfo[valueKey]
            if not possibleStats or not possibleValues then
                break
            end

            if type(possibleStats) ~= "table" then
                possibleStats = { possibleStats }
            end
            if type(possibleValues) ~= "table" then
                possibleValues = { possibleValues, possibleValues }
            end

            local valueRanges = {}

            for statIndex in possibleStats do
                local minIndex = statIndex * 2 - 1
                local maxIndex = statIndex * 2
                local minValue = tonumber(possibleValues[minIndex])
                local maxValue = tonumber(possibleValues[maxIndex])

                if not minValue or not maxValue then
                    minValue, maxValue = 0, 0
                end

                valueRanges[statIndex] = {
                    Min = minValue,
                    Max = maxValue
                }
            end

            equipmentInfo.Stats[index] = {
                Types = possibleStats,
                Values = valueRanges
            }
        end

        -- Passives
        for index = 1, 10 do
            local passives = sheetInfo[`Passive{index}`]
            if not passives then
                break
            end

            if type(passives) ~= "table" then
                passives = { passives }
            else
                for index, passiveName in passives do
                    passives[index] = string.gsub(passiveName, "^%s+", "")
                end
            end
            if #passives > 0 then
                table.insert(equipmentInfo.Passives, passives)
            end
        end

        -- Abilities
        for index = 0, 10 do
            local abilities = sheetInfo[`Ability{index == 0 and "" or index}`]
            if type(abilities) ~= "table" then
                abilities = { abilities }
            else
                for index, abilityName in abilities do
                    abilities[index] = string.gsub(abilityName, "^%s+", "")
                end
            end

            if #abilities > 0 then
                table.insert(equipmentInfo.Abilities, abilities)
            end
        end
    end

    return output
end
