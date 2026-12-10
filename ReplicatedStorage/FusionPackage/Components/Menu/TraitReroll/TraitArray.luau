local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local traitArray = scope:Computed(function(use, scope: typeof(scope))
        local traits = Dependencies.Information.Traits.TraitData
        local output = {}

        for trait in traits do
            table.insert(output, trait)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = use(traits[a]), use(traits[b])
            local chanceA = infoA.Chance or 100
            local chanceB = infoB.Chance or 100

            if chanceA ~= chanceB then
                return chanceA < chanceB
            end
            local damageA = infoA.Damage or 0
            local damageB = infoB.Damage or 0
            if damageA ~= damageB then
                return damageA < damageB
            end
            return a < b
        end)
        return output
    end)

    return traitArray
end
