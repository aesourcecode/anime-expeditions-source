local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    StatusEffectProcessor = require(Package.Components.Processors.StatusEffect)
}

type Properties = {
    Asset: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?,
    Upgrade: Fusion.UsedAs<number>?,
    UpgradeOffset: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local upgrade = scope:Computed(function(use, scope: typeof(scope))
        local upgradeOffset = use(props.UpgradeOffset) or 0
        local upgrade = use(props.Upgrade) or 0
        return upgrade + upgradeOffset
    end)

    local unitName = scope:Fallback(props.Asset, scope:KeyOf(props.Data, "Asset"))
    local upgradeStats = scope:KeyOf(Dependencies.Assets, unitName, "UpgradeInfo", upgrade)

    local unitEffects = scope:Fallback(scope:KeyOf(upgradeStats, "StatusEffects"), {})
    local stableKeys = scope:Freeze(scope:StableKeys(unitEffects))
    local statusEffectStateDict = scope:ForPairs(stableKeys, function(use, scope: typeof(scope), name: string)
        local data = scope:KeyOf(unitEffects, name)

        return name,
            table.freeze(scope:StatusEffectProcessor({
                Effect = name,
                Data = data
            }))
    end)

    return statusEffectStateDict
end
