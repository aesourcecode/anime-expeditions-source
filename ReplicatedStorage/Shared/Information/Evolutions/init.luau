local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Evolutions = {}
local evoUnitsDict = {}

Evolutions.Recipes = {} :: {
    [string]: {
        Requirements: { { Asset: string, Amount: number } }
    }
}
--[[
    ["Gems"] = {Amount = 1000},
    ["Marine Cape"] = {Amount = 1}
]]

-- Sheet recipes remain authoritative; local content fills only missing recipes.
function Evolutions:SetRecipes(recipes: {})
    self.Recipes = table.clone(recipes)
    for name, recipe in require(script.RecipeExtensions) do
        if self.Recipes[name] == nil then
            self.Recipes[name] = recipe
        end
    end
    table.clear(evoUnitsDict)
end

-- Returns the evolution result of the given unevolved unit's name.
function Evolutions:IsEvolvedUnit(unitName: string): boolean
    return Evolutions.Recipes[unitName] ~= nil
end

-- Returns the evolution recipe of the given evolved unit's name.
function Evolutions:GetRecipe(evoUnitName: string)
    return Evolutions.Recipes[evoUnitName]
end

-- Returns the evolution result of the given unevolved unit's name.
function Evolutions:GetFirstEvolvedUnit(unevoUnitName: string): string?
    local evoUnits = Evolutions:GetEvolvedUnits(unevoUnitName)
    return evoUnits[1]
end

function Evolutions:GetEvolvedUnits(unevoUnitName: string): { string }
    -- Empty results are cached too; SetRecipes clears the cache when recipes change.
    if evoUnitsDict[unevoUnitName] == nil then
        local output = {}
        evoUnitsDict[unevoUnitName] = output

        for evoUnitName, evoRecipe in Evolutions.Recipes do
            for _, requirementInfo in evoRecipe.Requirements do
                if requirementInfo.Asset == unevoUnitName then
                    table.insert(output, evoUnitName)
                end
            end
        end
        table.sort(output)
    end
    return evoUnitsDict[unevoUnitName]
end

function Evolutions:GetUnevolvedUnit(evoUnitName: string): string?
    local recipe = Evolutions:GetRecipe(evoUnitName)
    if not recipe then
        return
    end

    local requirements = recipe.Requirements
    for _, requirementInfo in requirements do
        local units = Evolutions:GetEvolvedUnits(requirementInfo.Asset)
        for _, unitName in units do
            if unitName == evoUnitName then
                return requirementInfo.Asset
            end
        end
    end
end

-- Returns the evolution tree of the given unit. Depth determines how many steps backward
-- and forward the tree will include.
function Evolutions:GetEvolutionTree(unitName: string, depth: number?): { string }
    local result = {}
    if not unitName then
        return result
    end

    local visited = { [unitName] = true }
    local maxDepth = math.max(0, depth or 1)

    local function collectEvolved(currentUnit: string, remainingDepth: number)
        if remainingDepth <= 0 then
            return
        end

        for _, evolvedUnit in self:GetEvolvedUnits(currentUnit) do
            if visited[evolvedUnit] then
                continue
            end

            visited[evolvedUnit] = true
            table.insert(result, evolvedUnit)

            collectEvolved(evolvedUnit, remainingDepth - 1)
        end
    end

    local function collectUnevolved(currentUnit: string, remainingDepth: number)
        if remainingDepth <= 0 then
            return
        end

        local unevolvedUnit = self:GetUnevolvedUnit(currentUnit)
        if not unevolvedUnit or visited[unevolvedUnit] then
            return
        end

        visited[unevolvedUnit] = true

        collectUnevolved(unevolvedUnit, remainingDepth - 1)
        table.insert(result, unevolvedUnit)
        collectEvolved(unevolvedUnit, remainingDepth)
    end

    collectUnevolved(unitName, maxDepth)
    table.insert(result, unitName)
    collectEvolved(unitName, maxDepth)

    return result
end

-- Returns the evolution recipe of the given evolved unit's name without the unevolved
-- unit.
function Evolutions:GetFilteredRecipe(evoUnitName: string)
    local recipeInfo = Evolutions.Recipes[evoUnitName] or {}
    local requirements = recipeInfo.Requirements

    if recipeInfo and requirements then
        local filteredRecipe = table.clone(recipeInfo)
        local filteredRequirements = table.clone(requirements)
        filteredRecipe.Requirements = filteredRequirements
        table.remove(filteredRequirements, 1)
        return filteredRecipe
    end
end

-- Returns is units are from the same evolution tree.
function Evolutions:AreRelatedUnits(unit1Name: string, unit2Name: string, depth: number?): boolean
    local tree1 = self:GetEvolutionTree(unit1Name, depth)
    local tree2 = self:GetEvolutionTree(unit2Name, depth)
    return table.find(tree1, unit2Name) ~= nil and table.find(tree2, unit1Name) ~= nil
end

-- Shiny transfer also accepts every unit ingredient of a fusion recipe. Keep this
-- separate from the general evolution tree used by ascension and cutscenes.
function Evolutions:GetShinyTransferUnits(unitName: string?): { string }
    local result = self:GetEvolutionTree(unitName)
    if not unitName then
        return result
    end

    local units = require(script.Parent.Units)
    local function include(name: string)
        if not table.find(result, name) then
            table.insert(result, name)
        end
    end

    for evolvedName, recipe in self.Recipes do
        if not units[evolvedName] then
            continue
        end
        for _, requirement in recipe.Requirements do
            local ingredient = requirement.Asset
            if not units[ingredient] then
                continue
            end
            if evolvedName == unitName then
                include(ingredient)
            elseif ingredient == unitName then
                include(evolvedName)
            end
        end
    end
    return result
end

function Evolutions:CanTransferShiny(unit1Name: string, unit2Name: string): boolean
    return table.find(self:GetShinyTransferUnits(unit1Name), unit2Name) ~= nil
        and table.find(self:GetShinyTransferUnits(unit2Name), unit1Name) ~= nil
end

function Evolutions:GetObtainmentCutsceneID(unitName: string, isShiny: boolean?): string?
    local directory = ReplicatedStorage.Assets.Cutscenes
    local toCheck = Evolutions:GetEvolutionTree(unitName)
    table.insert(toCheck, unitName)

    for _, treeUnit in toCheck do
        local shinyId = `{treeUnit}ShinyObtainmentCutscene`
        local cutsceneId = `{treeUnit}ObtainmentCutscene`

        if isShiny and directory:FindFirstChild(shinyId) then
            return shinyId
        end
        if directory:FindFirstChild(cutsceneId) then
            return cutsceneId
        end
    end
end

Evolutions:SetRecipes(Evolutions.Recipes)

return Evolutions
