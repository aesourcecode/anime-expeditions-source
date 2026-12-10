local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetInventory = Dependencies.ItemData
    local assetDict = scope:Computed(function(use, scope: typeof(scope))
        local assetInventory = use(assetInventory) or {}
        local output = {}

        for assetName in assetInventory do
            output[assetName] = true
        end
        return output
    end)
    local infoArrays = scope:Computed(function(use, scope: typeof(scope))
        local assetDict = use(assetDict) or {}
        local typeDict, subTypes = {}, {}
        local rarityDict, rarities = {}, {}

        for assetName in assetDict do
            local assetInfo = Dependencies.Information:GetAsset(assetName) or {}
            local subType, rarity = assetInfo.SubType, assetInfo.Rarity

            if subType then
                typeDict[subType] = true
            end
            if rarity then
                rarityDict[rarity] = true
            end
        end
        for subType in typeDict do
            table.insert(subTypes, subType)
        end
        for rarity in rarityDict do
            table.insert(rarities, rarity)
        end
        table.sort(subTypes)
        table.sort(rarities, function(a, b)
            local orderA = table.find(Dependencies.Information.OrderedRarities, a) or 0
            local orderB = table.find(Dependencies.Information.OrderedRarities, b) or 0
            if orderA ~= orderB then
                return orderA < orderB
            end
            return a < b
        end)
        return {
            SubTypes = subTypes,
            Rarities = rarities
        }
    end)

    return {
        SubType = {
            DisplayName = "Item Type",
            Values = scope:KeyOf(infoArrays, "SubTypes"),
            DisplayNames = Constants.AssetTypeDisplayNames,
            LayoutOrder = 1
        },
        Rarity = {
            DisplayName = "Rarity",
            Values = scope:KeyOf(infoArrays, "Rarities"),
            MaxSelections = math.huge,
            LayoutOrder = 2
        }
    }
end
