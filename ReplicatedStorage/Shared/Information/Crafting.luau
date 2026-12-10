local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

export type CraftingStation = "Crafting" | "Armory Forge"

local Crafting = {}

Crafting.Recipes = {} :: {
    [CraftingStation]: {
        [Types.AssetName]: { Types.Recipe }
    }
}

function Crafting:GetRecipes(assetName: string, craftingStation: CraftingStation?): { Types.Recipe }
    local craftingStation: CraftingStation = craftingStation or "Crafting"
    local stationRecipes = Crafting.Recipes[craftingStation] or {}
    return stationRecipes[assetName] or {}
end

function Crafting:GetRecipe(assetName: string, recipeIndex: number, craftingStation: CraftingStation?): Types.Recipe?
    local recipes = Crafting:GetRecipes(assetName, craftingStation)
    return recipes[recipeIndex]
end

function Crafting:HasRecipe(assetName: string, craftingStation: CraftingStation?): boolean
    local craftingStation: CraftingStation = craftingStation or "Crafting"
    local stationRecipes = Crafting.Recipes[craftingStation] or {}
    return stationRecipes[assetName] ~= nil
end

function Crafting:GetCraftingStations(assetName: string): { CraftingStation }
    local output = {}

    for craftingStation, stationRecipes in Crafting.Recipes do
        if stationRecipes[assetName] then
            table.insert(output, craftingStation)
        end
    end
    table.sort(output)
    return output
end

return Crafting
