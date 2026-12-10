local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    RequirementProcessor = require(Package.Components.Processors.Requirements)
}

type Properties = {
    Recipes: Fusion.UsedAs<{}>?,
    InventoryData: Fusion.UsedAs<{}>?,
    Asset: Fusion.UsedAs<string>?,
    RecipeIndex: Fusion.UsedAs<number>?,
    CraftingStation: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local craftingStation = scope:Fallback(props.CraftingStation, "Crafting")
    local recipes =
        scope:KeyOf(props.Recipes or scope:KeyOf(Dependencies.Crafting, "Recipes", craftingStation), props.Asset)
    local recipeInfo = scope:KeyOf(recipes, props.RecipeIndex or 1)
    local inventory = props.InventoryData or scope:KeyOf(Dependencies.PlayerData, "EquipmentData")
    local requirements = scope:Computed(function(use)
        local recipe = use(recipeInfo) or {}
        if not recipe.EquipmentTransfer then
            return recipe.Requirements or {}
        end
        local output = {}
        for index, requirement in recipe.Requirements or {} do
            local entry = table.clone(requirement)
            if Dependencies.Information:GetAssetType(entry.Asset) == "Equipment" then
                local owned = 0
                for _, data in use(inventory) or {} do
                    if
                        data.Asset == entry.Asset
                        and not data.Equipped
                        and not data.Favorited
                        and not data.Locked
                        and not data.ForceLocked
                    then
                        owned += 1
                    end
                end
                entry.Owned = owned
            end
            output[index] = entry
        end
        return output
    end)
    local recipeCount = scope:Length(recipes)

    local assetStates = scope:AssetInfoProcessor(props.Asset)
    local isStackable = scope:KeyOf(Dependencies.Information.AssetTypes, assetStates.Type, "Stackable")
    local requirementStates = scope:RequirementProcessor({
        Requirements = requirements
    })

    return Utils.merge(requirementStates, {
        Asset = props.Asset,
        CraftingStation = craftingStation,
        Recipes = recipes,
        RecipeCount = recipeCount,
        HasRecipe = scope:IsGreaterThan(recipeCount, 0),
        HasMultipleRecipes = scope:IsGreaterThan(recipeCount, 1),

        Recipe = recipeInfo,
        CraftableAmount = scope:Computed(function(use)
            local count = use(requirementStates.SufficientAmount)
            local recipe = use(recipeInfo)
            return if recipe and recipe.EquipmentTransfer then math.min(count, 1) else count
        end),
        Amount = scope:KeyOf(recipeInfo, "Amount"),
        LimitReached = assetStates.LimitReached,
        IsStackable = isStackable
    })
end

export type State = typeof(processor())
return processor
