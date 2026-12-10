local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EquipmentAssets = Assets:WaitForChild("Equipment")
local LootPlan = require(Shared:WaitForChild("LootPlan"))
local Units = require(Shared:WaitForChild("Information"):WaitForChild("Units"))
local Passives = require(Shared:WaitForChild("Information"):WaitForChild("Passives"))
local Abilities = require(Shared:WaitForChild("Information"):WaitForChild("Abilities"))
local Evolutions = require(Shared:WaitForChild("Information"):WaitForChild("Evolutions"))
local Types = require(Shared:WaitForChild("Types"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

local Equipment = {}
Equipment.Info = {}

export type EquipmentType = "Standard" | "Unit"
export type EquipmentInfo = {
    Name: string,
    DisplayName: string,
    Rarity: string,
    Description: string,
    Icon: string,
    Unit: string?,
    Stats: {
        [number]: {
            Types: { string },
            Values: { { Min: number, Max: number } }
        }
    },

    Passives: {
        [number]: { string }
    }?,

    Abilities: {
        [number]: { string }
    }?
}

Equipment.StatRarities = {
    [0.25] = "Rare",
    [0.5] = "Epic",
    [0.75] = "Legendary",
    [1] = "Mythic"
}

Equipment.StatChances = {
    Rare = 70,
    Epic = 25,
    Legendary = 4,
    Mythic = 1
}

Equipment.StatRange = {
    Rare = { 0.00, 0.24 },
    Epic = { 0.25, 0.49 },
    Legendary = { 0.5, 0.74 },
    Mythic = { 0.75, 1.00 }
}

Equipment.StandardEquipmentSlots = {
    Rare = 1,
    Epic = 1,

    Legendary = 2,
    Mythic = 2,
    Exclusive = 2,
    Secret = 2
}

Equipment.UnitEquipmentSlots = {
    Mythic = 1,
    Secret = 1,
    Exclusive = 1
}

Equipment.RerollItem = "EquipmentReroll"
Equipment.LockItem = "EquipmentLock"
Equipment.RerollDebounce = 1 / 30

-- Returns the specified unit's amount of "Standard Equipment" slots.
function Equipment:GetStandardSlots(unitRarity: string): number
    return self.StandardEquipmentSlots[unitRarity] or 0
end

-- Whether any Unit Equipment exists for the unit, listed under it or its unevolved form
local function hasUnitEquipment(unitName: string): boolean
    if #Equipment:GetUnitEquipment(unitName) > 0 then
        return true
    end

    local unevolvedName = Evolutions:GetUnevolvedUnit(unitName)
    return unevolvedName ~= nil and #Equipment:GetUnitEquipment(unevolvedName) > 0
end

-- Returns the specified unit's amount of "Unit Equipment" slots. With `unitName`, a unit
-- no Unit Equipment exists for gets none
function Equipment:GetUnitSlots(unitRarity: string, isEvolved: boolean?, unitName: string?): number
    if not isEvolved then
        return 0
    end
    if unitName and not hasUnitEquipment(unitName) then
        return 0
    end

    return Equipment.UnitEquipmentSlots[unitRarity] or 0
end

function Equipment:GetRandomRange(luck: number?, seed: number?): { [number]: number }
    local lootPlan = LootPlan.newSingle(seed)

    for rarity, weight in self.StatChances do
        lootPlan:AddLoot(rarity, weight)
    end

    local rarity = lootPlan:GetRandomLoot(luck)
    return self.StatRange[rarity]
end

-- Mirrors the weighted sampler without consuming a random roll.
function Equipment:GetStatRarityChances(luck: number?): { [string]: number }
    local lootPlan = LootPlan.newSingle(0)
    for rarity, weight in self.StatChances do
        lootPlan:AddLoot(rarity, weight)
    end

    local luck = luck or 1
    local multiplier = if luck >= 1 then luck else 1 / luck
    local first = if luck >= 1 then 1 else lootPlan.LootCount
    local last = if luck >= 1 then lootPlan.LootCount else 1
    local step = if luck >= 1 then 1 else -1
    local remaining = 1
    local output = {}

    for index = first, last, step do
        local loot = lootPlan.LootList[index]
        local chance = math.min(remaining, loot.weight * multiplier / lootPlan.TotalWeight)
        output[loot.name] = chance * 100
        remaining -= chance
    end
    return output
end

-- Returns an array of the specified unit's equipment slot types.
function Equipment:GetSlotTypes(unitRarity: string, isEvolved: boolean?, unitName: string?): { EquipmentType }
    local standardSlots = Equipment:GetStandardSlots(unitRarity)
    local unitSlots = Equipment:GetUnitSlots(unitRarity, isEvolved, unitName)
    local output = {}

    for index = 1, unitSlots do
        table.insert(output, "Unit")
    end
    for index = 1, standardSlots do
        table.insert(output, "Standard")
    end
    return output
end

-- Returns an array of the specified unit's equipment slot types.
function Equipment:GetSlotTypesFromName(unitName: string): { EquipmentType }
    local isEvolved = Evolutions:IsEvolvedUnit(unitName)
    local unitInfo = Units[unitName] or {}
    return Equipment:GetSlotTypes(unitInfo.Rarity, isEvolved, unitName)
end

-- Returns the total amount of available equipment slots.
function Equipment:GetTotalSlots(unitRarity: string, isEvolved: boolean?, unitName: string?): number
    return Equipment:GetStandardSlots(unitRarity) + Equipment:GetUnitSlots(unitRarity, isEvolved, unitName)
end

-- Returns whether or not the specified equipment is considered a "Unit Equipment"
function Equipment:IsUnitEquipment(equipmentName: string): boolean
    local equipmentInfo = Equipment:GetInfo(equipmentName) or {}
    return equipmentInfo.SubType == "Unit"
end

-- Returns whether or not the specified equipment info is considered a "Unit Equipment"
function Equipment:IsUnitEquipmentFromInfo(equipmentInfo: {}?): boolean
    local equipmentInfo = equipmentInfo or {}
    return equipmentInfo.SubType == "Unit"
end

-- Returns whether or not the equipment type is equippable to the slot type.
function Equipment:IsEquipmentTypeAllowed(equipmentType: EquipmentType, slotType: EquipmentType): boolean
    -- if slotType == "Standard" then return equipmentType == slotType end return true

    return equipmentType == slotType
end

-- Returns whether the specified equipment is a "Standard" or "Unit" equipment.
function Equipment:GetEquipmentType(equipmentName: string): EquipmentType
    if Equipment:IsUnitEquipment(equipmentName) then
        return "Unit"
    end
    return "Standard"
end

-- Returns whether the specified equipment info is a "Standard" or "Unit" equipment.
function Equipment:GetEquipmentTypeFromInfo(equipmentInfo: {}?): EquipmentType
    if Equipment:IsUnitEquipmentFromInfo(equipmentInfo) then
        return "Unit"
    end
    return "Standard"
end

-- Returns the equipment's info, including values like Rarity, Stats, Passives, etc.
function Equipment:GetInfo(equipmentName: string): EquipmentInfo?
    return Equipment.Info[equipmentName]
end

-- Returns an equipment stat's rarity, depending on the specified value of the roll.
function Equipment:GetStatRarity(statRoll: number?): string
    local statRoll = statRoll or 0
    local lowestRarity, lowestRoll

    for requiredRoll, rarity in Equipment.StatRarities do
        if not lowestRarity or (statRoll <= requiredRoll and requiredRoll < lowestRoll) then
            lowestRarity, lowestRoll = rarity, requiredRoll
        end
    end
    return lowestRarity
end

-- Returns an equipment stat's rarity, depending on the specified value of the roll.
function Equipment:GetAverageRarity(statRolls: { number }?): string
    local statRolls = statRolls or {}
    local totalRoll = 0

    for _, roll in statRolls do
        totalRoll += roll
    end
    return Equipment:GetStatRarity(totalRoll / math.max(#statRolls, 1))
end

-- Returns random quality number for a specific rarity
function Equipment:GetQualityForRarity(rarity: string, seed: number?): number?
    local random = Random.new(seed)

    local rarityThreshold
    for quality, rarityName in Equipment.StatRarities do
        if rarityName == rarity then
            rarityThreshold = quality
            break
        end
    end

    if not rarityThreshold then
        return nil
    end

    local minQuality = 0
    local maxQuality = (rarityThreshold == 1) and 1 or (rarityThreshold - 0.01)
    for quality, _ in Equipment.StatRarities do
        if quality < rarityThreshold and quality > minQuality then
            minQuality = quality
        end
    end

    return minQuality + random:NextNumber() * (maxQuality - minQuality)
end

function Equipment:GetEvolvedEquipmentData(
    equippedEquipmentData: { [string]: {} },
    unitData: Types.UnitData,
    evoUnit: string
): ({ [string]: string }, { string })
    local unevoUnit = unitData.Asset
    local equippedEquipment = unitData.Equipment or {}

    local unevoSlots = Equipment:GetSlotTypesFromName(unevoUnit)
    local evoSlots = Equipment:GetSlotTypesFromName(evoUnit)
    if #evoSlots == #unevoSlots then
        return equippedEquipment
    end

    local equipmentTypes, newEquipmentData = {}, {}
    local toUnequip = {}

    -- Store equipment ids by their equipment type
    for index in unevoSlots do
        local equipmentId = equippedEquipment[tostring(index)]
        local equipmentData = equippedEquipmentData[tostring(index)]
        if not equipmentId or not equipmentData then
            continue
        end

        local equipmentName = equipmentData.Asset
        local equipmentType = Equipment:GetEquipmentType(equipmentName)

        if not equipmentTypes[equipmentType] then
            equipmentTypes[equipmentType] = {}
        end
        table.insert(equipmentTypes[equipmentType], equipmentId)
    end

    -- Equip ids into allowed slots
    for index, slotType in evoSlots do
        local allowedEquipment = equipmentTypes[slotType] or {}
        local equipmentId = table.remove(allowedEquipment, 1)
        if equipmentId then
            newEquipmentData[tostring(index)] = equipmentId
        end
    end

    -- Unequip equipment that could not be equipped to new data
    for _, typeEquipment in equipmentTypes do
        for _, equipmentId in typeEquipment do
            table.insert(toUnequip, equipmentId)
        end
    end
    return newEquipmentData, toUnequip
end

function Equipment:GetRandomRarity()
    local list = {}
    for _, rarity in Equipment.StatRarities do
        table.insert(list, rarity)
    end
    return list[math.random(1, #list)]
end

function Equipment:GetRarity(statRolls: { number }): string
    local statCount = #statRolls
    local averageRoll = 0

    if statCount > 0 then
        for _, statRoll in statRolls do
            averageRoll += statRoll
        end
        averageRoll /= #statRolls
    end
    return Equipment:GetStatRarity(averageRoll)
end

function Equipment:GetCalculatedStats(equipmentData: { [string]: any }, maxRolls: boolean?): { [string]: number }
    local equipmentName = equipmentData.Asset
    local rolledStats = equipmentData.Stats or {}
    local equipmentInfo = Equipment:GetInfo(equipmentName) or {}
    local equipmentStats = equipmentInfo.Stats or {}
    local calculatedStats = {}

    for index, statInfo in equipmentStats do
        local statData = rolledStats[index] or {}
        local statIndex, statRoll = statData.Type or 1, statData.Value or 0
        local possibleStats, possibleValues = statInfo.Types, statInfo.Values

        local statName = possibleStats[statIndex] or possibleStats[1]
        local statRange = possibleValues[statIndex] or possibleValues[1]
        local min, max = statRange.Min, statRange.Max
        local range = max - min
        local rolledValue = if maxRolls then max else min + (range * statRoll)

        table.insert(calculatedStats, {
            Stat = statName,
            Value = math.round(rolledValue * 100) / 100
        })
    end
    return calculatedStats
end

function Equipment:GetStatTypes(equipmentData: { [string]: any }): { [string]: true }
    local equipmentName = equipmentData.Asset
    local rolledStats = equipmentData.Stats or {}
    local equipmentInfo = Equipment:GetInfo(equipmentName) or {}
    local equipmentStats = equipmentInfo.Stats or {}
    local output = {}

    for index, statInfo in equipmentStats do
        local statData = rolledStats[index] or {}
        local statIndex = statData.Type or 1
        local possibleStats = statInfo.Stats
        local statName = possibleStats[statIndex] or possibleStats[1]

        output[statName] = true
    end
    return output
end

function Equipment:GetCalculatedStat(equipmentData, stat: string): number?
    local calculatedStats = Equipment:GetCalculatedStats(equipmentData)
    local output = 0

    for _, statInfo in calculatedStats do
        if statInfo.Stat == stat then
            output += statInfo.Value
        end
    end
    return output
end

function Equipment:GetPassives(equipmentData)
    local equipmentName = equipmentData.Asset
    local equipmentPassiveData = equipmentData.Passives or {}

    local info = Equipment:GetInfo(equipmentName) or {}
    local passives = info.Passives or {}
    local output = {}

    for index, possiblePassives in passives do
        local passiveData = equipmentPassiveData[index] or {}
        local passiveIndex = passiveData.Type or 1
        output[index] = possiblePassives[passiveIndex] or possiblePassives[1]
    end
    return output
end

function Equipment:GetAbilities(equipmentData)
    local equipmentName = equipmentData.Asset
    local equipmentAbilityData = equipmentData.Abilities or {}

    local info = Equipment:GetInfo(equipmentName) or {}
    local abilities = info.Abilities or {}
    local output = {}

    for index, possibleAbilities in abilities do
        local abilityData = equipmentAbilityData[index] or {}
        local abilityIndex = abilityData.Type or 1
        output[index] = possibleAbilities[abilityIndex] or possibleAbilities[1]
    end
    return output
end

function Equipment:GetEquipments()
    local equipment = {}
    for equipmentName, equipmentInfo in Equipment.Info do
        if equipmentInfo.SubType == "Unit" then
            continue
        end
        table.insert(equipment, equipmentName)
    end
    return equipment
end

-- Return's a random standard equipment name
function Equipment:GetRandomEquipmentName(seed: number?)
    local equipments = self:GetEquipments()
    local random = Random.new(seed)
    return equipments[random:NextInteger(1, #equipments)]
end

-- Return's a randomized equipment data table for the given equipment or for a random
-- equipment
function Equipment:RollRandomEquipment(equipmentName: string?, luck: number?)
    local name = equipmentName or self:GetRandomEquipmentName()
    return TableUtils.Merge(Equipment:RollAll(name, luck), { Asset = name })
end

-- Return's all equipment names that belong to a specific unit
function Equipment:GetUnitEquipment(unitName: string): { string }
    local output = {}
    for equipmentName, equipmentInfo in Equipment.Info do
        if equipmentInfo.Unit == unitName then
            table.insert(output, equipmentName)
        end
    end
    return output
end

-- Return's table of stats for an equipment
function Equipment:RollStats(equipmentName: string, luck: number?): {}
    local equipmentInfo = Equipment:GetInfo(equipmentName)
    if not equipmentInfo then
        return {}
    end

    local output = {}
    for statIndex, statInfo in equipmentInfo.Stats do
        local randomIndex = math.random(1, #statInfo.Types)
        local randomRange = Equipment:GetRandomRange(luck)
        local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

        output[statIndex] = {
            Type = randomIndex,
            Value = randomValue
        }
    end
    return output
end

-- Return's table of passives for an equipment
function Equipment:RollPassives(equipmentName: string, luck: number?): {}?
    local equipmentInfo = Equipment:GetInfo(equipmentName)
    local passives = equipmentInfo and equipmentInfo.Passives or {}
    if #passives <= 0 then
        return
    end

    local passivesInfo = require(ReplicatedStorage.Shared.Information.Passives)

    local output = {}
    for index, possiblePassives in passives do
        local passiveIndex = math.random(#possiblePassives)
        local passiveName = possiblePassives[passiveIndex]
        local passiveInfo = passivesInfo:GetInfo(passiveName)
        if not passiveInfo then
            continue
        end

        local parameterRolls = {}
        for parameterIndex in passiveInfo.Parameters do
            local randomRange = Equipment:GetRandomRange(luck)
            local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100
            parameterRolls[parameterIndex] = randomValue
        end

        output[index] = {
            Type = passiveIndex,
            Values = parameterRolls
        }
    end
    return output
end

-- Return's table of abilities for an equipment
function Equipment:RollAbilities(equipmentName: string, luck: number?): {}?
    local equipmentInfo = Equipment:GetInfo(equipmentName)
    local abilities = equipmentInfo and equipmentInfo.Abilities or {}
    if #abilities <= 0 then
        return
    end

    local abilitiesInfo = require(ReplicatedStorage.Shared.Information.Abilities)

    local output = {}
    for index, possibleAbilities in abilities do
        local abilityIndex = math.random(#possibleAbilities)
        local abilityName = possibleAbilities[abilityIndex]
        local abilityInfo = abilitiesInfo:GetInfo(abilityName)
        if not abilityInfo then
            continue
        end

        local parameterRolls = {}
        for parameterIndex in abilityInfo.Parameters do
            local randomRange = Equipment:GetRandomRange(luck)
            local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100
            parameterRolls[parameterIndex] = randomValue
        end

        output[index] = {
            Type = abilityIndex,
            Values = parameterRolls
        }
    end
    return output
end

-- Return's all stats, passives, and abilities for an equipment
function Equipment:RollAll(equipmentName: string, luck: number?): { Stats: {}, Passives: {}?, Abilities: {}? }
    return {
        Stats = Equipment:RollStats(equipmentName, luck),
        Passives = Equipment:RollPassives(equipmentName, luck),
        Abilities = Equipment:RollAbilities(equipmentName, luck)
    }
end

function Equipment:GetPassiveRarity(passiveName: string, parameterRolls: { [number]: number }?): string
    local passiveInfo: Passives.PassiveInfo = Passives:GetInfo(passiveName) or {}
    local passiveParameters = passiveInfo.Parameters or {}
    local parameterRolls = parameterRolls or {}
    local totalSum = 0

    for index, parameterInfo in passiveParameters do
        local parameterRoll = parameterRolls[index] or 0
        totalSum += parameterRoll
    end

    local averageRoll = totalSum / #passiveParameters
    return Equipment:GetStatRarity(averageRoll)
end

function Equipment:GetAbilityRarity(abilityName: string, parameterRolls: { [number]: number }?): string
    local abilityInfo: Abilities.AbilityInfo = Abilities:GetInfo(abilityName) or {}
    local abilityParameters = abilityInfo.Parameters or {}
    local parameterRolls = parameterRolls or {}
    local totalSum = 0

    for index, parameterInfo in abilityParameters do
        local parameterRoll = parameterRolls[index] or 0
        totalSum += parameterRoll
    end
    local averageRoll = totalSum / #abilityParameters
    return Equipment:GetStatRarity(averageRoll)
end

-- Return's a table of rolled equipment for a unit's Unit equipment slot
function Equipment:GiveUnitGuaranteedEquipment(unitName: string)
    local slotTypes = Equipment:GetSlotTypesFromName(unitName)
    local unitEquipment = Equipment:GetUnitEquipment(unitName)
    local equipment = {}

    for slotIndex, slotType in slotTypes do
        if slotType == "Unit" and unitEquipment[1] then
            equipment[slotIndex] = Equipment:RollRandomEquipment(unitEquipment[1])
        end
    end

    return equipment
end

-- Return's a list of unique standard equipment names
function Equipment:GetRandomUniqueEquipments(count: number, exclusion: {}?): { string }
    local pool = {}
    local exclusion = exclusion or {}
    for equipmentName, equipmentInfo in Equipment.Info do
        if Equipment:IsUnitEquipment(equipmentName) then
            continue
        end

        local isExcluded = exclusion[equipmentName] or table.find(exclusion, equipmentName)
        if isExcluded then
            continue
        end
        table.insert(pool, equipmentName)
    end
    return TableUtils.GetRandomUnique(pool, count)
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            Equipment.Info[child.Name] = result
        end
    end
end
for _, child in EquipmentAssets:GetChildren() do
    loadChild(child)
end
EquipmentAssets.ChildAdded:Connect(loadChild)

return Equipment
