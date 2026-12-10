local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    StatusEffectIcon = require(Package.Components.Icons.StatusEffect)
}

type Properties = {
    StatusEffects: Fusion.UsedAs<{ [string]: Fusion.UsedAs<number> }>,
    -- [effectName] = { Stacks, Factor, Capped }, for effects that stack in place
    StatusEffectStacks: Fusion.UsedAs<{ [string]: Fusion.UsedAs<{}?> }>?,
    LayoutOrder: number?,
    StableIdentity: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    LayoutOrder = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local sortedEffects = scope:Computed(function(use, scope: typeof(scope))
        local statusEffects = use(props.StatusEffects) or {}
        local output = {}

        for statusEffect, count in statusEffects do
            table.insert(output, statusEffect)
        end
        table.sort(output, function(a, b)
            local countA = use(statusEffects[a]) or 0
            local countB = use(statusEffects[b]) or 0
            if countA ~= countB then
                return countA > countB
            end
            return a < b
        end)
        return output
    end)

    if props.StableIdentity then
        local rankByEffect = scope:Computed(function(use)
            local ranks = {}
            for index, effect in use(sortedEffects) do
                ranks[effect] = index
            end
            return ranks
        end)
        local stableEffects = scope:StableKeys(props.StatusEffects)

        return scope:ForPairs(stableEffects, function(use, scope: typeof(scope), effect: string)
            local count = scope:KeyOf(props.StatusEffects, effect)
            local stacks = scope:KeyOf(props.StatusEffectStacks, effect)
            local rank = scope:KeyOf(rankByEffect, effect)

            return effect,
                scope:StatusEffectIcon({
                    Size = UDim2.fromScale(1, 1),
                    Effect = effect,
                    Count = count,
                    Stacks = stacks,
                    Animated = false,
                    HasGlow = false,
                    LayoutOrder = scope:Computed(function(use)
                        return (props.LayoutOrder * 1000) + (use(rank) or 0)
                    end),

                    [Keys.TooltipPosition] = props[Keys.TooltipPosition],

                    [Children] = scope:New "UIAspectRatioConstraint" {}
                })
        end)
    end

    local stableKeys = scope:StableKeys(sortedEffects)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), index: number)
        local effect = scope:KeyOf(sortedEffects, index)
        local count = scope:KeyOf(props.StatusEffects, effect)
        local stacks = scope:KeyOf(props.StatusEffectStacks, effect)

        return index,
            scope:StatusEffectIcon({
                Size = UDim2.fromScale(1, 1),
                Effect = effect,
                Count = count,
                Stacks = stacks,
                Animated = false,
                HasGlow = false,
                LayoutOrder = (props.LayoutOrder * 1000) + index,

                [Keys.TooltipPosition] = props[Keys.TooltipPosition],

                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
    end)
end
