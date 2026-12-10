local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameModifiers =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("GameModifiers"))

local function getEquipmentData(equipmentName: string)
    local equipmentStats, passives, abilities = {}, {}, {}

    for index = 1, 10 do
        equipmentStats[index] = {
            Stat = 1,
            Value = 0.5
        }
        passives[index] = {
            Passive = 1,
            Values = {}
        }
        abilities[index] = {
            Ability = 1,
            Values = {}
        }

        for _ = 1, 10 do
            table.insert(passives[index].Values, 0.5)
            table.insert(abilities[index].Values, 0.5)
        end
    end
    return {
        Asset = equipmentName,
        Stats = equipmentStats,
        Passives = passives,
        Abilities = abilities
    }
end

-- Header spacing is presentation-only; accept both "Unit1" and "Unit 1".
local function normalizeRow(row: {}): {}
    local normalized = table.clone(row)
    for key, value in row do
        if type(key) ~= "string" then
            continue
        end
        local compact = string.gsub(key, "%s+", "")
        if normalized[compact] == nil then
            normalized[compact] = value
        end
    end
    return normalized
end

local function optionalBoolean(value, name: string): boolean?
    if value == nil or value == "" then
        return nil
    end
    if type(value) == "boolean" then
        return value
    end
    local text = string.lower(tostring(value))
    assert(text == "true" or text == "false", `{name} must be TRUE or FALSE`)
    return text == "true"
end

local function asArray(value): { any }
    if value == nil or value == "" then
        return {}
    end
    if type(value) == "table" then
        return value
    end
    return { value }
end

return function(data: { [number]: {} })
    local output = {}

    for _, row in data do
        local row = normalizeRow(row)
        local unitName = row.TrialUnit
        if not unitName then
            continue
        end

        -- Hotbar
        local hotbar = {}

        for index = 1, 6 do
            local hotbarUnit = row[`Unit{index}`]
            if not hotbarUnit then
                continue
            end

            local trait = row[`Unit{index}Trait`]
            local skin = row[`Unit{index}Skin`]
            local equipment = row[`Unit{index}Equip`] or {}
            local equipmentData = {}
            local trialEquipment = {}
            for slotIndex, equipmentName in asArray(row[`Unit{index}TrialEquipment`]) do
                trialEquipment[tostring(slotIndex)] = equipmentName
            end

            if type(equipment) ~= "table" then
                equipment = { equipment }
            end

            for slotIndex, equipmentName in equipment do
                equipmentData[tostring(slotIndex)] = getEquipmentData(equipmentName)
            end

            hotbar[tostring(index)] = {
                Asset = hotbarUnit,
                UseOwnedUnit = optionalBoolean(row[`Unit{index}UseOwnedUnit`], `Unit{index}UseOwnedUnit`) or false,
                TrialEquipment = trialEquipment,
                Trait = trait,
                Skin = skin,
                EquipmentData = equipmentData
            }
        end

        -- Game Modifiers
        local gameModifierArray = row.GameModifiers
        local gameModifierValueArray = row.GMValues
        local gameModifiers = {}

        if type(gameModifierArray) ~= "table" then
            gameModifierArray = { gameModifierArray }
        end
        if type(gameModifierValueArray) ~= "table" then
            gameModifierValueArray = { gameModifierValueArray }
        end
        for index, gameModifier in gameModifierArray do
            local modifierInfo = GameModifiers.List[gameModifier]
            if not modifierInfo then
                warn(`Unknown game modifier {gameModifier} for unit trial {unitName}!`)
                continue
            end

            local value = gameModifierValueArray[index]
            local parsedValue = tonumber(value) or value
            gameModifiers[gameModifier] = if parsedValue ~= nil then parsedValue else modifierInfo.DefaultValue
        end

        -- Enemy Resistances
        local enemyResistanceArray = row.ElementModifiers
        local enemyResistanceValueArray = row.EMValues
        local enemyResistances = {}

        if type(enemyResistanceArray) ~= "table" then
            enemyResistanceArray = { enemyResistanceArray }
        end
        if type(enemyResistanceValueArray) ~= "table" then
            enemyResistanceValueArray = { enemyResistanceValueArray }
        end
        for index, resistanceType in enemyResistanceArray do
            local value = enemyResistanceValueArray[index]
            local parsedValue = tonumber(value)
            if not parsedValue then
                warn(`Invalid enemy resistance {resistanceType} {value} for unit trial {unitName}!`)
                continue
            end

            enemyResistances[resistanceType] = parsedValue
        end

        -- Other
        local isSpecialEntry = optionalBoolean(row.SpecialEntry, "Special Entry")
        local fillEmptySlots = optionalBoolean(row.FillEmptySlots, "Fill Empty Slots")
        local quality = if row.TrialEquipmentQuality ~= nil then tonumber(row.TrialEquipmentQuality) else nil
        assert(
            row.TrialEquipmentQuality == nil or (quality and quality >= 0 and quality <= 1),
            "Trial Equipment Quality must be between 0 and 1"
        )
        local displayName = row.DisplayName

        output[unitName] = {
            TrialUnit = unitName,
            DisplayName = displayName,
            Description = if type(row.Description) == "table"
                then table.concat(row.Description, ", ")
                else row.Description,
            ShowInTrialList = optionalBoolean(row.ShowInTrialList, "Show In Trial List") or false,
            RequiredUnit = row.RequiredUnit,
            TrialEquipmentQuality = quality,
            FeaturedEquipment = row.FeaturedEquipment,
            IsSpecialEntry = if isSpecialEntry ~= nil then isSpecialEntry else row.FeaturedEquipment ~= nil,
            FillEmptySlots = fillEmptySlots,

            TeamPreset = hotbar,
            GameModifiers = gameModifiers,
            EnemyResistances = enemyResistances
        }
    end

    return output
end
