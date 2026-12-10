--[[

AscensionsCore

Implements ascension rules against the lazily resolved, fully initialized Information
aggregate without requiring its public facade.

--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
const Resolver = require("./Resolver")

local Ascensions = {}
Ascensions.MaxLevel = 3

Ascensions.Recipes = {}

-- Units that always have this ascension, whatever the copy they evolved from had. Set on
-- evolving and once on existing copies (FixedAscensionRepair, whose key needs bumping
-- when a unit is added here)
Ascensions.FixedLevels = {
    IchigoVasto = Ascensions.MaxLevel
}

Ascensions.ElementToSpriteConversion = {
    ["Flame"] = "SpriteRed",
    ["Neutral"] = "SpriteBlue",
    ["Hydro"] = "SpriteBlue",
    ["Ice"] = "SpriteBlue",
    ["Dark"] = "SpritePurple",
    ["Plasma"] = "SpritePurple",
    ["Poison"] = "SpritePurple",
    ["Light"] = "SpriteYellow",
    ["Farm"] = "SpriteYellow",
    ["Gale"] = "SpriteGreen",
    ["Terra"] = "SpriteGreen",
    ["Grey"] = "SpriteGrey",
    ["Rainbow"] = "SpriteRainbow"
}

Ascensions.SpritesRequired = {
    [1] = {
        Legendary = 2
    },
    [2] = {
        Legendary = 2
    },
    [3] = {
        Legendary = 2
    }
}

Ascensions.Stats = {
    {
        Damage = 0.05
    },
    {
        Range = 0.05
    },
    {
        Damage = 0.1
    }
}

function Ascensions:GetSpriteFromElement(element: string?)
    return Ascensions.ElementToSpriteConversion[element] or "SpriteGrey"
end

function Ascensions:ConvertSpritesToAssets(
    ascension: number,
    element: string?
): { [number]: { Asset: string, Amount: number } }
    local output = {}

    for item, amount in Ascensions.SpritesRequired[ascension] do
        local spriteName = item == "Legendary" and self:GetSpriteFromElement(element) or self:GetSpriteFromElement(item)
        table.insert(output, { Asset = spriteName, Amount = amount })
    end

    return output
end

function Ascensions:GetFixedLevel(unitName: string): number?
    return Ascensions.FixedLevels[unitName]
end

function Ascensions:GetAscensionStats(ascension: number?): { [string]: number }?
    if not ascension then
        return
    end

    local info: { [string]: number } = {}
    for i = 1, ascension do
        local aStats = Ascensions.Stats[i]
        if not aStats then
            continue
        end
        for stat, value in aStats do
            info[stat] = (info[stat] or 0) + value
        end
    end

    return info
end

function Ascensions:GetAscensionRecipe(
    unitName: string,
    currentAscension: number?,
    ascensionCount: number?
): Types.Recipe
    const Information = Resolver.get()
    local currentAscension = currentAscension or 0
    local ascensionCount = ascensionCount or 1
    local targetAscension = currentAscension + ascensionCount
    local unitInfo = Information:GetAsset(unitName) :: Resolver.Asset

    local recipe = {
        Amount = 1,
        Requirements = {}
    }

    for ascension = currentAscension + 1, currentAscension + ascensionCount do
        local requirements = Ascensions.Recipes[unitName] or self:ConvertSpritesToAssets(ascension, unitInfo.Element)
        TableUtils.MutExtend(recipe.Requirements, requirements)
    end

    recipe.Requirements = Information:MergeAssetRequirements(recipe.Requirements)
    return recipe
end

function Ascensions:IsAscensionAllowed(unitName: string): boolean
    const Information = Resolver.get()
    local unitInfo = Information:GetAsset(unitName) or {}
    return unitInfo.Rarity == "Mythic"
end

-- Keep sacrifice eligibility separate from cosmetic and shiny-transfer relationships.
function Ascensions:GetSacrificeUnits(unitName: string?): { string }
    const Information = Resolver.get()
    local units = Information.Units
    if not unitName or not units[unitName] then
        return {}
    end

    local evolutions = Information.Evolutions
    local output = {}
    local function include(asset: string)
        if units[asset] and not table.find(output, asset) then
            table.insert(output, asset)
        end
    end

    for _, asset in evolutions:GetEvolutionTree(unitName) do
        if asset == unitName or evolutions:AreRelatedUnits(unitName, asset) then
            include(asset)
        end
    end

    local recipe = evolutions:GetRecipe(unitName)
    for _, requirement in recipe and recipe.Requirements or {} do
        if (requirement.Amount or 1) > 0 then
            include(requirement.Asset)
        end
    end
    return output
end

function Ascensions:CanUseSacrifice(unitName: string, sacrificeName: string): boolean
    return table.find(self:GetSacrificeUnits(unitName), sacrificeName) ~= nil
end

return Ascensions
