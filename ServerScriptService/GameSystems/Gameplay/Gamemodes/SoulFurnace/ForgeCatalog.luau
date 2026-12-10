-- Snapshot recipes once per run so replicated indexes and purchases stay aligned.
local Catalog = {}

local GLOBAL_RECIPES = {
    FinalBoss = true,
    OpenPath = true,
    ClosePath = true,
    Concert = true,
    MonsterMash = true
}

function Catalog.Build(config: any, traits: { [string]: any }): any
    local output = table.clone(config)
    output.Recipes = {}
    for recipeId, sourceRecipe in config.Recipes do
        local recipe = table.clone(sourceRecipe)
        recipe.Target = if GLOBAL_RECIPES[recipeId] then "Global" else "Self"
        if recipe.Repeatable == nil then
            recipe.Repeatable = true
        end
        output.Recipes[recipeId] = recipe
    end
    output.RecipeOrder = table.clone(config.RecipeOrder)
    local names = {}
    for name, info in traits do
        if type(info) == "table" and info.Rarity == "Mythic" and not info.Hidden and not info.Unobtainable then
            table.insert(names, name)
        end
    end
    table.sort(names)
    for _, name in names do
        local recipeId = `TraitTome:{name}`
        local recipe = table.clone(config.MythicTraitRecipe)
        if name == "Unbound" then
            recipe.Cost = config.UnboundTraitCost or recipe.Cost
        end
        recipe.Name = `{traits[name].DisplayName or name} Tome`
        recipe.Trait = name
        recipe.Category = "MythicTraits"
        recipe.Target = "Self"
        recipe.Repeatable = true
        output.Recipes[recipeId] = recipe
        table.insert(output.RecipeOrder, recipeId)
    end
    return output
end

return Catalog
