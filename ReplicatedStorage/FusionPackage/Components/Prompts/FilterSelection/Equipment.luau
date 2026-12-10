local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local equipmentInventory = Dependencies.EquipmentData
    local equipmentDict = scope:Computed(function(use, scope: typeof(scope))
        local equipmentInventory = use(equipmentInventory) or {}
        local output = {}

        for equipmentId, equipmentData in equipmentInventory do
            local equipmentData = use(equipmentData) or {}
            output[equipmentData.Asset] = true
        end
        return output
    end)
    local equipmentStats = scope:Computed(function(use, scope: typeof(scope))
        local Equipment = Dependencies.Information.Equipment
        local equipmentDict = use(equipmentDict) or {}
        local statDict, output = {}, {}

        for equipmentName in equipmentDict do
            local equipmentInfo = Equipment:GetInfo(equipmentName) or {}
            local equipmentStats = equipmentInfo.Stats or {}

            for _, statInfo in equipmentStats do
                local possibleStats = statInfo.Types or {}

                for _, stat in possibleStats do
                    statDict[stat] = true
                end
            end
        end
        for stat in statDict do
            table.insert(output, stat)
        end
        table.sort(output, function(a, b)
            local orderA = Constants.StatLayoutOrders[a] or 0
            local orderB = Constants.StatLayoutOrders[b] or 0
            if orderA ~= orderB then
                return orderA < orderB
            end
            return a < b
        end)
        return output
    end)
    local equipmentUnits = scope:Computed(function(use, scope: typeof(scope))
        local Equipment = Dependencies.Information.Equipment
        local equipmentDict = use(equipmentDict) or {}
        local output = {}

        for equipmentName in equipmentDict do
            local equipmentInfo = Equipment:GetInfo(equipmentName) or {}
            local requiredUnit = equipmentInfo.Unit

            if requiredUnit then
                output[requiredUnit] = { Asset = requiredUnit }
            end
        end
        return output
    end)

    return {
        EquippingUnit = {
            DisplayName = "Required Unit",
            Values = equipmentUnits,
            Type = "AssetSelection",
            LayoutOrder = 1
        },
        EquipmentType = {
            DisplayName = "Equipment Type",
            Values = { "Standard", "Unit" },
            LayoutOrder = 2
        },
        Rarity = {
            DisplayName = "Rarity",
            Values = Dependencies.Information.OrderedRarities,
            Gradients = Colors.Gradients,
            MaxSelections = math.huge,
            LayoutOrder = 3
        },
        EquipmentStat = {
            DisplayName = "Sort by Stat",
            Sorter = true,
            Values = equipmentStats,
            Icons = {
                Damage = Images.StatIcons.Damage,
                Range = Images.StatIcons.Range,
                SPA = Images.StatIcons.SPA
            },
            Gradients = {
                Damage = Colors.Gradients.DamageStat,
                Range = Colors.Gradients.RangeStat,
                SPA = Colors.Gradients.SPAStat
            },
            DisplayNames = Constants.StatDisplayNames,
            LayoutOrder = 4
        },
        Extra = {
            DisplayName = "Extra",
            Values = { "Locked", "Favorited" },
            Icons = {
                Favorited = Images.Icons_26px.Star,
                Locked = Images.Icons_26px.Locked
            },
            Gradients = {
                Favorited = Colors.Gradients.BrightYellow,
                Locked = Colors.Gradients.White
            },
            MaxSelections = math.huge,
            LayoutOrder = 5
        }
    }
end
