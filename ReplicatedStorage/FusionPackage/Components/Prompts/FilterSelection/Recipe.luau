local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    CraftingStation: Fusion.UsedAs<string>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local stationRecipes = scope:KeyOf(Dependencies.Information.Crafting.Recipes, props.CraftingStation)
    local assetTypes = scope:Computed(function(use, scope: typeof(scope))
        local stationRecipes = use(stationRecipes) or {}
        local output = {}

        for assetName in stationRecipes do
            local assetType = Dependencies.Information:GetAssetType(assetName)
            if not assetType then
                continue
            end

            if not table.find(output, assetType) then
                table.insert(output, assetType)
            end
        end
        return output
    end)
    local infoArrays = scope:Computed(function(use, scope: typeof(scope))
        local assetDict = use(stationRecipes) or {}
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
        AssetType = {
            DisplayName = "Type",
            Values = assetTypes,
            DisplayNames = Constants.AssetTypeDisplayNames,
            MaxSelections = math.huge,
            LayoutOrder = 1
        },
        SubType = {
            DisplayName = "Sub Type",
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
