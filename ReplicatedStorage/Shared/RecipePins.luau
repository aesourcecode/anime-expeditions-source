local RecipePins = {}

RecipePins.MaxPins = 5
RecipePins.MaxAmount = 1000

export type Pin = {
    Kind: "Crafting" | "Evolution",
    Asset: string,
    CraftingStation: string?,
    RecipeIndex: number?,
    UnitID: string?,
    Amount: number,
    PinnedAt: number?
}

local function validString(value)
    return type(value) == "string" and #value > 0 and #value <= 128
end

local function integer(value, maximum)
    return type(value) == "number" and value >= 1 and value <= maximum and value % 1 == 0
end

local function encode(value)
    return `{#value}:{value}`
end

-- Length-prefixed fields keep asset/station names from colliding with separators.
function RecipePins.Key(pin): string?
    if type(pin) ~= "table" or not validString(pin.Asset) then
        return nil
    end
    if pin.Kind == "Crafting" then
        local station = pin.CraftingStation or "Crafting"
        local index = pin.RecipeIndex or 1
        if not validString(station) or not integer(index, 1000) then
            return nil
        end
        return `Crafting:{encode(station)}:{encode(pin.Asset)}:{index}`
    elseif pin.Kind == "Evolution" and validString(pin.UnitID) then
        return `Evolution:{encode(pin.Asset)}:{encode(pin.UnitID)}`
    end
    return nil
end

function RecipePins.Resolve(pin, information, forgeSpriteReduction: number?)
    if not RecipePins.Key(pin) then
        return nil
    end
    if pin.Kind == "Evolution" then
        return information.Evolutions.Recipes[pin.Asset]
    end
    local station = information.Crafting.Recipes[pin.CraftingStation or "Crafting"]
    local recipes = station and station[pin.Asset]
    local recipe = recipes and recipes[pin.RecipeIndex or 1]
    if not recipe or pin.CraftingStation ~= "Armory Forge" or (forgeSpriteReduction or 0) <= 0 then
        return recipe
    end

    -- Match the forge's configured research discount without changing the definition.
    local requirements = table.clone(recipe.Requirements)
    for index, requirement in requirements do
        local asset = requirement.Asset
        if type(asset) == "string" and string.find(asset, "Sprite") then
            local adjusted = table.clone(requirement)
            adjusted.Amount = math.max((adjusted.Amount or 0) - forgeSpriteReduction, 0)
            requirements[index] = adjusted
            break
        end
    end
    local adjustedRecipe = table.clone(recipe)
    adjustedRecipe.Requirements = requirements
    return adjustedRecipe
end

-- The server derives the saved record and recipe from authoritative definitions.
-- Unpinning remains possible if a recipe or the selected unit has since disappeared.
function RecipePins.Update(pins, request, pinned, information, units, now)
    local key = RecipePins.Key(request)
    if not key or type(pinned) ~= "boolean" then
        return nil, "Invalid recipe pin"
    end
    if not pinned then
        if not pins[key] then
            return nil
        end
        local output = table.clone(pins)
        output[key] = nil
        return output
    end

    local recipe = RecipePins.Resolve(request, information)
    if not recipe or type(recipe.Requirements) ~= "table" then
        return nil, "This recipe is no longer available"
    end
    local amount = request.Amount or 1
    if not integer(amount, RecipePins.MaxAmount) then
        return nil, "Invalid recipe amount"
    end
    if request.Kind == "Evolution" then
        local unit = units[request.UnitID]
        local base = recipe.Requirements[1]
        if not unit or not base or unit.Asset ~= base.Asset then
            return nil, "Select a unit for this evolution first"
        end
        amount = 1
    end

    local count = 0
    for _ in pins do
        count += 1
    end
    if not pins[key] and count >= RecipePins.MaxPins then
        return nil, `You can pin up to {RecipePins.MaxPins} recipes`
    end
    if pins[key] and pins[key].Amount == amount then
        return nil
    end

    local record: Pin = {
        Kind = request.Kind,
        Asset = request.Asset,
        Amount = amount,
        PinnedAt = if pins[key] then pins[key].PinnedAt else now
    }
    if request.Kind == "Evolution" then
        record.UnitID = request.UnitID
    else
        record.CraftingStation = request.CraftingStation or "Crafting"
        record.RecipeIndex = request.RecipeIndex or 1
    end
    local output = table.clone(pins)
    output[key] = record
    return output
end

-- Maximum matching prevents two requirements from counting the same unique item.
-- Constrained copies can displace a generic match, so recipe order is irrelevant.
function RecipePins.Allocate(pools, goals)
    local counts = table.create(#goals, 0)
    -- Most recipes have only one unique ingredient. Count it in one pass rather than
    -- repeatedly searching previously assigned copies for large quantities.
    if #goals == 1 then
        for _ in pools[1] do
            if counts[1] >= goals[1] then
                break
            end
            counts[1] += 1
        end
        return counts
    end
    local owners = {}
    local function assign(index, visited, visitedRequirements)
        if visitedRequirements[index] then
            return false
        end
        visitedRequirements[index] = true
        for id in pools[index] do
            local previous = owners[id]
            if visited[id] or previous == index then
                continue
            end
            visited[id] = true
            if not previous or assign(previous, visited, visitedRequirements) then
                owners[id] = index
                return true
            end
        end
        return false
    end
    for index, goal in goals do
        for _ = 1, goal do
            if not assign(index, {}, {}) then
                break
            end
        end
    end
    for _, index in owners do
        counts[index] += 1
    end
    return counts
end

return table.freeze(RecipePins)
