local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local FormattedStat = require(script.Parent)
local Components = {
    FormattedStat = FormattedStat
}

return function(scope: Fusion.Scope, props: FormattedStat.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:FormattedStat(Utils.merge(props, {
        Value = props.NextValue,
        Upgrade = scope:Computed(function(use, scope: typeof(scope))
            local upgrade = use(props.Upgrade) or 0
            return upgrade + 1
        end)
    }))
end
