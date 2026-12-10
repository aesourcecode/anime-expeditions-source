local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope, buffs: Fusion.UsedAs<{}>)
    local scope = innerScope(scope, Fusion, State)

    return scope:Computed(function(use, scope: typeof(scope))
        local UnitUtils = use(Dependencies.UnitUtils) or {}
        if UnitUtils.GetTotalBuffMultipliers then
            local buffs = use(buffs) or {}
            local buffData = {}

            for _, buffState in buffs do
                table.insert(buffData, use(buffState))
            end
            return {
                Multiply = UnitUtils:GetTotalBuffMultipliers(buffData),
                Add = UnitUtils:GetTotalBuffAdditions(buffData)
            }
        end
        return {}
    end)
end
