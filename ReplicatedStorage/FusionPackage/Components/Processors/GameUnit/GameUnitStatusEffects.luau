local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    StatusEffectProcessor = require(Package.Components.Processors.StatusEffect)
}

type Properties = {
    GameData: Fusion.UsedAs<{
        StatusEffects: Fusion.UsedAs<{
            [string]: { any }
        }>
    }>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local statusEffects = scope:KeyOf(props.GameData, "StatusEffects")
    local stableKeys = scope:Freeze(scope:StableKeys(statusEffects))

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), name: string)
        return name,
            table.freeze(scope:StatusEffectProcessor({
                Effect = name,
                Data = scope:KeyOf(statusEffects, name)
            }))
    end)
end
