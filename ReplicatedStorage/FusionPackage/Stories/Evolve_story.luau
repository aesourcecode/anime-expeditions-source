local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local RequiredUnits = require(Package.Components.Processors.EvolutionRequiredUnits)
local State = require(Package.State)
local UILabs = require(script.Parent["ui-labs"])
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local scoped = Fusion.scoped

local Components = {
    Evolve = require(Package.Components.Menu.Evolve),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local recipes = Dependencies.Information.Evolutions.Recipes
local recipeNames, baseAssets, assetSet = {}, {}, {}

for name, recipe in recipes do
    table.insert(recipeNames, name)
    for _, requirement in recipe.Requirements or {} do
        if Dependencies.Information:GetAssetType(requirement.Asset) ~= "Unit" then
            continue
        end
        assetSet[requirement.Asset] = true
    end
end
table.sort(recipeNames)
for asset in assetSet do
    table.insert(baseAssets, asset)
end
table.sort(baseAssets)

local function makeInventory()
    local inventory = {}
    for _, asset in baseAssets do
        for copy = 1, 4 do
            inventory[`{asset}-{copy}`] = {
                Asset = asset,
                Level = copy * 20,
                EXP = 0,
                Shiny = copy == 2,
                Locked = if copy == 3 then true else nil,
                InTrainingGrounds = if copy == 4 then true else nil,
                Equipment = {},
                StatPotential = {
                    Damage = { Potential = "B", Range = 0.5 },
                    Range = { Potential = "B", Range = 0.5 },
                    SPA = { Potential = "B", Range = 0.5 }
                }
            }
        end
    end
    return inventory
end

return {
    fusion = Fusion,
    controls = {
        Recipe = UILabs.Choose(recipeNames, 1),
        AdditionalUnit = UILabs.Choose({ "From recipe", "Different unit", "Same unit" }, 1),
        MaterialsReady = true
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)
        local size = scope:Value(Vector2.new(1280, 800))
        local deviceScale = scope:Computed(function(use)
            local size = use(size)
            return math.clamp(math.min((size.X - 160) / 1200, (size.Y - 120) / 680), 0.1, 1)
        end)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(16, 18, 23),
            Parent = props.target,
            [Out("AbsoluteSize")] = size,

            [Children] = scope:Computed(function(use, scope)
                local recipeName = use(props.controls.Recipe)
                local additionalUnit = use(props.controls.AdditionalUnit)
                local inventory = makeInventory()
                local baseRecipe = recipes[recipeName]
                local baseAsset = baseRecipe and baseRecipe.Requirements[1].Asset

                local fixtureRecipes = {}
                -- Recipe changes stay in this local fixture. Shared sheet data is never
                -- edited.
                local function getRecipe(name)
                    if fixtureRecipes[name] then
                        return fixtureRecipes[name]
                    end
                    local recipe = recipes[name]
                    if not recipe then
                        return
                    end
                    local output = Utils.deepCopy(recipe)
                    local primary = output.Requirements[1].Asset

                    if additionalUnit == "Same unit" then
                        table.insert(output.Requirements, 2, { Asset = primary, Amount = 1 })
                    elseif additionalUnit == "Different unit" then
                        for _, asset in baseAssets do
                            if asset ~= primary then
                                table.insert(output.Requirements, 2, { Asset = asset, Amount = 1 })
                                break
                            end
                        end
                    end
                    for _, requirement in output.Requirements do
                        if Dependencies.Information:GetAssetType(requirement.Asset) == "Unit" then
                            continue
                        end
                        requirement.Owned = scope:Computed(function(use)
                            return if use(props.controls.MaterialsReady) then requirement.Amount or 1 else 0
                        end)
                    end
                    fixtureRecipes[name] = output
                    return output
                end

                return scope:Evolve({
                    UnitID = baseAsset and `{baseAsset}-1`,
                    EvolvedUnit = recipeName,
                    InventoryData = inventory,
                    DeviceScale = deviceScale,
                    OnClose = function() end,
                    RequiredUnitSelection = function(scope, selectionProps)
                        return RequiredUnits(
                            scope,
                            Utils.merge(selectionProps, {
                                GetRecipe = getRecipe
                            })
                        )
                    end,
                    OnEvolve = function()
                        return true
                    end
                })
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
