local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local statGrades = Dependencies.Information.StatPotential.Stats.Damage
    local statArray = scope:Computed(function(use, scope: typeof(scope))
        local statGrades = use(statGrades)
        local output = {}

        for statGrade in statGrades do
            table.insert(output, statGrade)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = use(statGrades[a]), use(statGrades[b])
            local orderA = infoA.Order or 100
            local orderB = infoB.Order or 100

            if orderA ~= orderB then
                return orderA < orderB
            end
            return a < b
        end)
        return output
    end)

    return statArray
end
