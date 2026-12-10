local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local traitArray = scope:Computed(function(use, scope: typeof(scope))
        local Traits = Dependencies.Information.Traits.TraitData
        local output = {}

        for trait in Traits do
            table.insert(output, trait)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = peek(Traits[a]), peek(Traits[b])
            local chanceA = infoA.Chance or math.huge
            local chanceB = infoB.Chance or math.huge
            if chanceA ~= chanceB then
                return chanceA < chanceB
            end
            return a < b
        end)
        return output
    end)

    return {
        Order = {
            "SortBy",
            "Rarity",
            -- "Typing", "Element",
            "Extra",
            "Trait",
            "DamageStat",
            "RangeStat",
            "SPAStat"
        },
        DisplayNames = {
            SortBy = "Sort by Stat",
            -- Typing = "Typing", Element = "Element",
            DamageStat = "Damage Grade",
            RangeStat = "Range Grade",
            SPAStat = "SPA Grade",
            Extra = "Extra Filters"
        },
        Values = {
            Rarity = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Exclusive" },
            SortBy = { "Damage", "Range", "SPA", "Farm", "Cost", "Level" },
            Trait = traitArray,
            -- Typing = getFilterOptions("Typing"), Element = {"Water", "Nature", "Fire",
            -- "Light", "Dark", "Perfect Seal", "Neutral"},
            DamageStat = { "C", "B", "A", "S", "SS", "SSS", "Z" },
            RangeStat = { "C", "B", "A", "S", "SS", "SSS", "Z" },
            SPAStat = { "C", "B", "A", "S", "SS", "SSS", "Z" },
            Extra = { "Shiny", "Favorited", "Cosmetic", "Tradable" }
        }
    }
end
