local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local innerScope = Fusion.innerScope

export type SortParameters = {
    EquippingUnit: Fusion.UsedAs<string>?,
    EquippingUnitID: Fusion.UsedAs<string>?,
    EquipmentStat: Fusion.UsedAs<string>?
}

export type Properties = {
    Assets: Fusion.UsedAs<{}>,
    Sorter: Fusion.UsedAs<string>,
    InventoryData: Fusion.UsedAs<{}>?,
    Parameters: Fusion.UsedAs<SortParameters>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Reversed: Fusion.UsedAs<boolean>?,
    [any]: any
}

type SortContext = {
    EquippingUnit: string?,
    EquippingUnitID: string?,
    EquipmentStat: string?
}

type SortRecord = {
    Id: any,
    IdSortValue: string,

    Data: {},
    Info: {},

    AssetName: string,
    Type: string,
    SubType: string,

    TypeOrder: number,
    SubTypeOrder: number,
    RarityOrder: number,

    Owned: boolean,
    EquippedRank: number,
    Favorited: number,
    AllowedUnitRank: number,

    DisplayName: string,
    AssetSortValue: string,

    Shiny: boolean,
    Evolved: boolean,
    Amount: number,
    Level: number,
    InTrainingGrounds: boolean,

    [string]: any
}

type Sorter = {
    Prepare: ((record: SortRecord, context: SortContext) -> ())?,
    Compare: (a: SortRecord, b: SortRecord, context: SortContext) -> number?
}

local EMPTY = {}

local orderedAssetTypes = Dependencies.Information.OrderedAssetTypes
local orderedRarities = Constants.OrderedRarities
local orderedSubTypes = Constants.OrderedSubTypes
local negativeStats = Constants.NegativeStats

local assetInfoCache = {}
local evolvedCache = {}
local sortOrderCache = {}
local warnedSorters = {}

local function compareNumbers(a: number, b: number, higherFirst: boolean): number?
    if a == b then
        return nil
    end

    if higherFirst then
        return if a > b then -1 else 1
    else
        return if a < b then -1 else 1
    end
end

local function compareStrings(a: string, b: string, lowerFirst: boolean?): number?
    if a == b then
        return nil
    end

    if lowerFirst == false then
        return if a > b then -1 else 1
    else
        return if a < b then -1 else 1
    end
end

local function compareBools(a: boolean, b: boolean, trueFirst: boolean): number?
    if a == b then
        return nil
    end

    if trueFirst then
        return if a then -1 else 1
    else
        return if a then 1 else -1
    end
end

local function fieldNumberSorter(field: string, higherFirst: boolean): Sorter
    return {
        Compare = function(a, b)
            return compareNumbers(a[field] or 0, b[field] or 0, higherFirst)
        end
    }
end

local function fieldStringSorter(field: string, lowerFirst: boolean?): Sorter
    return {
        Compare = function(a, b)
            return compareStrings(a[field] or "", b[field] or "", lowerFirst)
        end
    }
end

local function fieldBoolSorter(field: string, trueFirst: boolean): Sorter
    return {
        Compare = function(a, b)
            return compareBools(a[field] == true, b[field] == true, trueFirst)
        end
    }
end

local function getAssetInfo(assetName: string)
    local cached = assetInfoCache[assetName]
    if cached ~= nil then
        return if cached == false then nil else cached
    end

    local assetInfo = Dependencies.Information:GetAsset(assetName)
    assetInfoCache[assetName] = assetInfo or false

    return assetInfo
end

local function getEvolved(assetName: string): boolean
    local cached = evolvedCache[assetName]
    if cached ~= nil then
        return cached
    end

    local evolved = Actions.IsEvolvedUnit(assetName) == true
    evolvedCache[assetName] = evolved

    return evolved
end

local function getCalculatedStat(info: {}, data: {}, stat: string): number
    local upgradeInfo = info.UpgradeInfo
    if type(upgradeInfo) ~= "table" then
        return 0
    end

    local upgradeStats = upgradeInfo[0]
    if upgradeStats == nil then
        return 0
    end

    local calculatedStats = Actions.GetCalculatedStatsFromData(upgradeStats, data)
    if type(calculatedStats) ~= "table" then
        return 0
    end

    return calculatedStats[stat] or 0
end

local function getEquipmentStatValue(info: {}, data: {}, requiredStat: string?): number?
    if not requiredStat then
        return nil
    end

    local infoStats = info.Stats
    local dataStats = data.Stats

    if type(infoStats) ~= "table" or type(dataStats) ~= "table" then
        return nil
    end

    for statIndex, statData in dataStats do
        if type(statData) ~= "table" then
            continue
        end

        local statInfo = infoStats[statIndex]
        if type(statInfo) ~= "table" then
            continue
        end

        local possibleStats = statInfo.Types
        if type(possibleStats) ~= "table" then
            continue
        end

        local statType = statData.Type
        if possibleStats[statType] ~= requiredStat then
            continue
        end

        local possibleValues = statInfo.Values
        local statValues = type(possibleValues) == "table" and possibleValues[statType] or nil

        if type(statValues) ~= "table" then
            return statData.Value or 0
        end

        local statRoll = statData.Value or 0
        local min = statValues.Min or 0
        local max = statValues.Max or 0

        return min + ((max - min) * statRoll)
    end

    return nil
end

local function getEquipmentQuality(info: {}, data: {}): number
    local infoStats = info.Stats
    local dataStats = data.Stats

    if type(infoStats) ~= "table" or type(dataStats) ~= "table" then
        return 0
    end

    local count = #dataStats
    if count <= 0 then
        return 0
    end

    local total = 0

    for statIndex in infoStats do
        local statData = dataStats[statIndex]
        if type(statData) == "table" then
            total += statData.Value or 0
        end
    end

    return total / count
end

local function getAverageValues(dataList: any): number
    if type(dataList) ~= "table" then
        return 0
    end

    local total = 0
    local count = 0

    for _, data in dataList do
        if type(data) ~= "table" then
            continue
        end

        local values = data.Values
        if type(values) ~= "table" then
            continue
        end

        for _, value in values do
            if type(value) == "number" then
                total += value
                count += 1
            end
        end
    end

    if count <= 0 then
        return 0
    end

    return total / count
end

local function statSorter(stat: string, higherFirst: boolean): Sorter
    local field = `Calculated{stat}`

    return {
        Prepare = function(record)
            if record.Type ~= "Unit" then
                record[field] = nil
                return
            end

            record[field] = getCalculatedStat(record.Info, record.Data, stat)
        end,

        Compare = function(a, b)
            if a.Type ~= "Unit" or b.Type ~= "Unit" then
                return nil
            end

            return compareNumbers(a[field] or 0, b[field] or 0, higherFirst)
        end
    }
end

local sorters: { [string]: Sorter } = {
    Type = fieldNumberSorter("TypeOrder", true),
    SubType = fieldNumberSorter("SubTypeOrder", true),
    Owned = fieldBoolSorter("Owned", true),
    Favorited = fieldNumberSorter("Favorited", true),
    AllowedUnit = fieldNumberSorter("AllowedUnitRank", true),
    Rarity = fieldNumberSorter("RarityOrder", true),
    DisplayName = fieldStringSorter("DisplayName", true),
    Asset = fieldStringSorter("AssetSortValue", true),
    Shiny = fieldBoolSorter("Shiny", true),
    NonShiny = fieldBoolSorter("Shiny", false),
    Amount = fieldNumberSorter("Amount", true),
    Level = fieldNumberSorter("Level", true),
    Newest = fieldNumberSorter("ObtainedAt", true),
    Oldest = fieldNumberSorter("ObtainedAt", false),
    Training = fieldBoolSorter("InTrainingGrounds", false),
    PortalTier = fieldNumberSorter("Tier", true),
    PortalAugment = fieldNumberSorter("Augment", true),
    HasPity = fieldBoolSorter("HasPity", true),

    Equipped = {
        Compare = function(a, b)
            return compareNumbers(a.EquippedRank, b.EquippedRank, true)
        end
    },

    Evolved = {
        Prepare = function(record)
            record.Evolved = getEvolved(record.AssetName)
        end,

        Compare = function(a, b)
            return compareBools(a.Evolved, b.Evolved, true)
        end
    },

    EquipmentStat = {
        Prepare = function(record, context)
            record.EquipmentStatValue = getEquipmentStatValue(record.Info, record.Data, context.EquipmentStat)
            record.EquipmentStatIsNegative = context.EquipmentStat ~= nil
                and negativeStats[context.EquipmentStat] == true
        end,

        Compare = function(a, b)
            local valueA = a.EquipmentStatValue
            local valueB = b.EquipmentStatValue

            if valueA == valueB then
                return nil
            end

            if valueA == nil then
                return 1
            end

            if valueB == nil then
                return -1
            end

            return compareNumbers(valueA, valueB, not a.EquipmentStatIsNegative)
        end
    },

    EquipmentQuality = {
        Prepare = function(record)
            record.EquipmentQuality = getEquipmentQuality(record.Info, record.Data)
        end,

        Compare = function(a, b)
            return compareNumbers(a.EquipmentQuality or 0, b.EquipmentQuality or 0, true)
        end
    },

    EquipmentPassives = {
        Prepare = function(record)
            record.EquipmentPassives = getAverageValues(record.Data.Passives)
        end,

        Compare = function(a, b)
            return compareNumbers(a.EquipmentPassives or 0, b.EquipmentPassives or 0, true)
        end
    },

    EquipmentAbilities = {
        Prepare = function(record)
            record.EquipmentAbilities = getAverageValues(record.Data.Abilities)
        end,

        Compare = function(a, b)
            return compareNumbers(a.EquipmentAbilities or 0, b.EquipmentAbilities or 0, true)
        end
    },

    Damage = statSorter("Damage", true),
    Range = statSorter("Range", true),
    SPA = statSorter("SPA", false),
    Farm = statSorter("Farm", true),
    Cost = statSorter("Cost", true)
}

local sortOrders = {
    Default = {
        "Type",
        "Owned",
        "Equipped",
        "Favorited",
        "Training",
        "AllowedUnit",
        "Rarity",
        "SubType",
        "Level",
        "DisplayName",
        "Asset",
        "PortalTier",
        "PortalAugment",
        "Evolved",
        "Shiny"
    },

    Equipment = {
        "EquipmentStat",
        "AllowedUnit",
        "Owned",
        "Equipped",
        "Favorited",
        "Rarity",
        "DisplayName",
        "Asset",
        "EquipmentQuality",
        "EquipmentPassives",
        "EquipmentAbilities"
    },

    UnitIndex = {
        "Rarity",
        "NonShiny",
        "DisplayName",
        "Asset"
    },

    Rewards = {
        "HasPity",
        "Type",
        "Rarity",
        "SubType",
        "Amount",
        "DisplayName",
        "Asset",
        "Shiny"
    },

    None = {}
}

local function getSortOrder(sorterName: string?): { string }
    sorterName = sorterName or "Default"

    local directOrder = sortOrders[sorterName]
    if directOrder then
        return directOrder
    end

    local cachedOrder = sortOrderCache[sorterName]
    if cachedOrder then
        return cachedOrder
    end

    if sorters[sorterName] then
        local order = table.clone(sortOrders.Default)
        local existingIndex = table.find(order, sorterName)

        if existingIndex then
            table.insert(order, 1, table.remove(order, existingIndex))
        else
            table.insert(order, 1, sorterName)
        end

        sortOrderCache[sorterName] = order
        return order
    end

    if not warnedSorters[sorterName] then
        warn(`Unable to find sorter {sorterName}`)
        warnedSorters[sorterName] = true
    end

    return sortOrders.Default
end

local function prepareSorters(records: { SortRecord }, sortOrder: { string }, context: SortContext)
    for _, sorterName in sortOrder do
        local sorter = sorters[sorterName]
        local prepare = sorter and sorter.Prepare

        if not prepare then
            continue
        end

        for _, record in records do
            prepare(record, context)
        end
    end
end

local function compareBySortOrder(
    a: SortRecord,
    b: SortRecord,
    sortOrder: { string },
    context: SortContext,
    reversed: boolean
): boolean
    for _, sorterName in sortOrder do
        local sorter = sorters[sorterName]
        if not sorter then
            continue
        end

        local result = sorter.Compare(a, b, context)

        if result ~= nil then
            if reversed then
                return result > 0
            else
                return result < 0
            end
        end
    end

    if reversed then
        return a.IdSortValue > b.IdSortValue
    else
        return a.IdSortValue < b.IdSortValue
    end
end

local function createRecord(assetId: any, rawData: any, context: SortContext): SortRecord?
    local hasData = rawData ~= nil
    local data = if type(rawData) == "table" then rawData else EMPTY
    local assetName = data.Asset or assetId
    local assetInfo = getAssetInfo(assetName)

    if not assetInfo then
        return nil
    end

    local owned = hasData or assetInfo.Owned == true

    if assetInfo.Hidden and not owned then
        return nil
    end

    local assetType = assetInfo.Type or "Item"
    local assetSubType = assetInfo.SubType or "Material"

    local equipped = data.Equipped
    local equippedRank = 0

    if equipped ~= nil then
        equippedRank = 1

        if context.EquippingUnitID ~= nil and equipped == context.EquippingUnitID then
            equippedRank = 2
        end
    end

    local allowedUnitRank = 0

    if context.EquippingUnit ~= nil then
        if Dependencies.Information:IsUnitAllowed(assetInfo.Unit, context.EquippingUnit) then
            allowedUnitRank = 1
        end
    end

    local amount = data.Amount or 0
    if type(amount) == "table" then
        amount = amount[1]
    end

    return {
        Id = assetId,
        IdSortValue = tostring(assetId),

        Data = data,
        Info = assetInfo,

        AssetName = assetName,
        Type = assetType,
        SubType = assetSubType,

        TypeOrder = orderedAssetTypes[assetType] or 100,
        SubTypeOrder = orderedSubTypes[assetSubType] or 100,
        RarityOrder = orderedRarities[assetInfo.Rarity] or 0,

        Owned = owned,
        EquippedRank = equippedRank,
        Favorited = data.Favorited or 0,
        AllowedUnitRank = allowedUnitRank,

        DisplayName = assetInfo.DisplayName or "",
        AssetSortValue = assetInfo.Asset or assetName,

        Shiny = data.Shiny == true,
        Evolved = false,
        Amount = amount,
        Level = data.Level or 0,
        ObtainedAt = data.ObtainedAt or 0,
        InTrainingGrounds = data.InTrainingGrounds == true,
        Tier = data.Tier or 0,
        Augment = data.Augment or 0,
        HasPity = data.Pity ~= nil
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    return scope:Computed(function(use)
        local assets = use(props.Assets) or EMPTY
        local inventoryData = use(props.InventoryData) or assets
        local parameters = use(props.Parameters) or EMPTY

        local context: SortContext = {
            EquippingUnit = parameters.EquippingUnit and use(parameters.EquippingUnit) or nil,
            EquippingUnitID = parameters.EquippingUnitID and use(parameters.EquippingUnitID) or nil,
            EquipmentStat = parameters.EquipmentStat and use(parameters.EquipmentStat) or nil
        }

        local sorterName = use(props.Sorter)
        local sortOrder = getSortOrder(sorterName)

        local records = {}

        for assetId in assets do
            local rawData = use(inventoryData[assetId])
            local record = createRecord(assetId, rawData, context)

            if record then
                table.insert(records, record)
            end
        end

        if not use(props.Disabled) then
            prepareSorters(records, sortOrder, context)

            local reversed = use(props.Reversed) == true

            table.sort(records, function(a, b)
                return compareBySortOrder(a, b, sortOrder, context, reversed)
            end)
        end

        local output = table.create(#records)

        for index, record in records do
            output[index] = record.Id
        end

        return output
    end)
end
