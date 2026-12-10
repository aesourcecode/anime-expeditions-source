local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    return {
        Rarity = {
            DisplayName = "Rarity",
            Values = Dependencies.Information.OrderedRarities,
            MaxSelections = math.huge,
            LayoutOrder = 1
        }
    }
end
