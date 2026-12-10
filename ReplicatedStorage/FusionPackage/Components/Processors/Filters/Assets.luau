local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local PassiveStatusEffects = require(Package.Utils.PassiveStatusEffects)
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

export type Properties = {
    Assets: Fusion.UsedAs<{}>,
    Filters: Fusion.UsedAs<{
        EquippingUnit: Fusion.UsedAs<string>?,
        EquippingUnitID: Fusion.UsedAs<string>?,
        EquippingSlotIndex: Fusion.UsedAs<number>?
    }>,
    InventoryData: Fusion.UsedAs<{}>?,
    Info: Fusion.UsedAs<{}>?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

local function statusEffectFilter(_, info: {}, data: {}, filterValue: {}): number?
    local upgradeInfo = info.UpgradeInfo or {}

    for _, upgradeStats in upgradeInfo do
        local statusEffects = upgradeStats.StatusEffects or {}
        local tags = upgradeStats.Tags or {}
        for _, passive in upgradeStats.Passives or {} do
            for _, statusEffect in PassiveStatusEffects[passive] or {} do
                if filterValue[statusEffect] then
                    return true
                end
            end
        end

        for statusEffect in statusEffects do
            if filterValue[statusEffect] then
                return true
            end
        end
        for _, tag in tags do
            if filterValue[tag] then
                return true
            end
        end
    end
    return false
end

local function tagFilter(_, info: {}, data: {}, filterValue: {}): number?
    local upgradeInfo = info.UpgradeInfo or {}

    for _, upgradeStats in upgradeInfo do
        local tags = upgradeStats.Tags or {}

        for _, tag in tags do
            if filterValue[tag] then
                return true
            end
        end
    end
    return false
end

local function getEquipmentStatValue(_, info: {}, data: {}, requiredStat: string): number?
    local infoStats = info.Stats or {}
    local dataStats = data.Stats or {}

    for statIndex, statInfo in infoStats do
        local possibleStats = statInfo.Types or {}
        local statData = dataStats[statIndex] or {}
        local typeIndex = statData.Type or 1
        local stat = possibleStats[typeIndex]
        if stat ~= requiredStat then
            continue
        end

        local statRoll = statData.Value or 0
        local possibleValues = statInfo.Values or {}
        local statValues = possibleValues[typeIndex] or {}
        local min = statValues.Min or 0
        local max = statValues.Max or 0
        local range = max - min
        return min + (range * statRoll)
    end
end

local function getStatPotentialFilter(stat: "Damage" | "Range" | "SPA")
    return function(_, info: {}, data: {}, filterValue: {})
        local statPotential = data.StatPotential or {}
        local potentialData = statPotential[stat] or {}
        local potential = potentialData.Potential

        if filterValue[potential] then
            return true
        end
        if string.find(potential, "S") then
            return false
        end

        for allowedPotential in filterValue do
            if string.find(potential, allowedPotential :: string) then
                return true
            end
        end
        return false
    end
end

local function checkInfoKey(key: any)
    return function(_, toCheck: {}, _, filterValue: {})
        local value = toCheck[key]
        return filterValue[value] ~= nil
    end
end

local function checkDataKey(key: any)
    return function(_, _, toCheck: {}, filterValue: {})
        local value = toCheck[key]
        return filterValue[value] ~= nil
    end
end

local function checkInfoDataKey(key: any)
    return function(_, info: {}, data: {}, filterValue: {})
        local infoValue = info[key]
        local dataValue = data[key]
        return filterValue[infoValue] ~= nil or filterValue[dataValue] ~= nil
    end
end

local filterFunctions = {
    Asset = checkDataKey("Asset"),
    AssetType = checkInfoKey("Type"),
    SubType = checkInfoKey("SubType"),
    Rarity = checkInfoKey("Rarity"),
    Element = checkInfoKey("Element"),
    Archetype = checkInfoKey("Archetype"),
    TypeKey = checkInfoKey("TypeKey"),
    Trait = checkDataKey("Trait"),
    StatusEffect = statusEffectFilter,
    Tag = tagFilter,

    SortBy = function() end,
    DamageStat = getStatPotentialFilter("Damage"),
    RangeStat = getStatPotentialFilter("Range"),
    SPAStat = getStatPotentialFilter("SPA"),

    EquippingSlotIndex = function() end,
    EquippingUnit = function(_, info: {}, data: {}, filterValue: {}, props: Properties)
        local filters = peek(props.Filters) or {}
        local slotIndex = peek(filters.EquippingSlotIndex)
        local unitID = peek(filters.EquippingUnitID)
        if slotIndex and unitID then
            return
        end

        if slotIndex then
            local unitName = next(filterValue)
            local equipmentType = Dependencies.Information.Equipment:GetEquipmentType(info.Asset)
            local slotTypes = Dependencies.Information.Equipment:GetSlotTypesFromName(unitName)
            local slotType = slotTypes[slotIndex]
            return Dependencies.Information.Equipment:IsEquipmentTypeAllowed(equipmentType, slotType)
        end
        local requiredUnit = info.Unit
        for _, unitName in Dependencies.Information:GetAllowedUnits(requiredUnit) do
            if filterValue[unitName] ~= nil then
                return true
            end
        end
        return false
    end,
    EquippingUnitID = function(_, info: {}, data: {}, filterValue: {}, props: Properties)
        if info.Type ~= "Equipment" then
            return
        end

        local filters = peek(props.Filters) or {}
        local slotIndex = peek(filters.EquippingSlotIndex)
        if not slotIndex then
            return
        end

        local playerData = peek(Dependencies.PlayerData) or {}
        local unitInventory = playerData.UnitData or {}
        local unitNames = {}

        local unitId = next(filterValue)
        local unitData = unitInventory[unitId] or {}
        local unitName = unitData.Asset
        if not unitName then
            return
        end

        local equipmentType = Dependencies.Information.Equipment:GetEquipmentType(info.Asset)
        local slotTypes = Dependencies.Information.Equipment:GetSlotTypesFromName(unitName)
        local slotType = slotTypes[slotIndex]
        return Dependencies.Information.Equipment:IsEquipmentTypeAllowed(equipmentType, slotType)
    end,
    EquipmentStat = function(_, info: {}, data: {}, filterValue: {})
        for statName in filterValue do
            local statValue = getEquipmentStatValue(info, data, statName)
            if not statValue then
                return false
            end
        end
    end,
    EquipmentType = function(_, info: {}, data: {}, filterValue: {})
        local equipmentType = Dependencies.Information.Equipment:GetEquipmentType(info.Asset)
        return filterValue[equipmentType] ~= nil
    end,
    SlotType = function(_, info: {}, data: {}, filterValue: {})
        local equipmentType = Dependencies.Information.Equipment:GetEquipmentType(info.Asset)
        return filterValue[equipmentType] ~= nil
    end,
    Sprite = function(_, info: {}, data: {})
        local assetName = info.Asset or ""
        return string.sub(assetName, 1, 6) ~= "Sprite"
    end,

    PortalTier = function(_, info: {}, data: {}, filterValue: {})
        local portalTier = Dependencies.Information.Portals:GetPortalDisplayTier(data)
        return filterValue[portalTier] ~= nil
    end,
    PortalModifier = function(_, info: {}, data: {}, filterValue: {})
        local modifiers = Dependencies.Information.Portals:GetModifiersFromData(data)
        for modifier in filterValue do
            if not modifiers[modifier] then
                return false
            end
        end
    end,
    PortalElement = function(_, info: {}, data: {}, filterValue: {})
        local resistances = Dependencies.Information.Portals:GetElementResistancesFromData(data)
        for element in filterValue do
            if not resistances[element] then
                return false
            end
        end
    end,
    PortalArchetype = function(_, info: {}, data: {}, filterValue: {})
        local resistances = Dependencies.Information.Portals:GetArchetypeResistancesFromData(data)
        for archetype in filterValue do
            if not resistances[archetype] then
                return false
            end
        end
    end,

    Extra = function(_, info: {}, data: {}, filterValue: {})
        if filterValue.Tradable ~= nil then
            local isTradable = info.Tradable ~= nil
            if isTradable ~= filterValue.Tradable then
                return false
            end
        end
        if filterValue.Limited ~= nil then
            local isLimited = info.Limited == true
            if isLimited ~= filterValue.Limited then
                return false
            end
        end
        if filterValue.Favorited ~= nil then
            local isFavorited = data.Favorited ~= nil
            if isFavorited ~= filterValue.Favorited then
                return false
            end
        end
        if filterValue.Locked ~= nil then
            local isLocked = data.Locked ~= nil
            if isLocked ~= filterValue.Locked then
                return false
            end
        end
        if filterValue.Shiny ~= nil then
            local isShiny = data.Shiny == true
            if isShiny ~= filterValue.Shiny then
                return false
            end
        end
        if filterValue.InTrainingGrounds ~= nil then
            local isTraining = data.InTrainingGrounds == true
            if isTraining ~= filterValue.InTrainingGrounds then
                return false
            end
        end
        if filterValue.Equipped ~= nil then
            local isEquipped = data.Equipped == true
            if isEquipped ~= filterValue.Equipped then
                return false
            end
        end
        if filterValue.Cosmetic and not Dependencies.Information:IsCosmeticAvaliable(info.Asset) then
            return false
        end
    end,

    Blacklist = function(assetId: string, info: {}, data: {}, filterValue: {})
        for key, value in filterValue do
            if key == "ID" then
                if type(value) == "table" then
                    if not next(value) then
                        continue
                    end

                    if value[assetId] then
                        return false
                    end
                elseif value == assetId then
                    return false
                end
            else
                local infoValue, dataValue = info[key], data[key]

                if type(value) == "table" then
                    if not next(value) then
                        continue
                    end

                    if value[infoValue] or value[dataValue] then
                        return false
                    end
                elseif value == infoValue or value == dataValue then
                    return false
                end
            end
        end
    end,
    Whitelist = function(assetId: string, info: {}, data: {}, filterValue: {})
        for key, value in filterValue do
            if key == "ID" then
                if type(value) == "table" then
                    if not next(value) then
                        continue
                    end

                    if not value[assetId] then
                        return false
                    end
                elseif value ~= assetId then
                    return false
                end
            else
                local infoValue, dataValue = info[key], data[key]

                if typeof(value) == "table" then
                    if not next(value) then
                        continue
                    end

                    if not value[infoValue] and not value[dataValue] then
                        return false
                    end
                elseif value ~= infoValue and value ~= dataValue then
                    return false
                end
            end
        end
    end
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    return scope:Computed(function(use, scope: typeof(scope))
        local assets = use(props.Assets) or {}
        local inventoryData = use(props.InventoryData) or assets
        local filters = use(props.Filters) or {}
        local info = use(props.Info) or {}
        local output, infoDict = table.clone(assets), {}

        for assetId in assets do
            local assetData = use(inventoryData[assetId])
            local assetName = type(assetData) == "table" and assetData.Asset or assetId
            local assetInfo = info[assetName] or Dependencies.Information:GetAsset(assetName)
            local isOwned = assetData ~= nil or (assetInfo and assetInfo.Owned)

            if assetInfo and (not assetInfo.Hidden or isOwned) then
                infoDict[assetId] = assetInfo
            else
                output[assetId] = nil
            end
        end

        if not use(props.Disabled) then
            for filterName, filterValue in filters do
                local filterValue = use(filterValue)
                local filterFunction = filterFunctions[filterName] or checkInfoDataKey(filterName)
                if not filterFunction then
                    continue
                end

                if type(filterValue) == "table" then
                    if next(filterValue) == nil then
                        continue
                    end
                else
                    filterValue = { [filterValue] = true }
                end

                for assetId in output do
                    local assetData = use(inventoryData[assetId]) or {}
                    local assetInfo = infoDict[assetId] or {}
                    local filterResult = filterFunction(assetId, assetInfo, assetData, filterValue, props)

                    if filterResult == false then
                        output[assetId] = nil
                    end
                end
            end
        end
        return output
    end)
end
