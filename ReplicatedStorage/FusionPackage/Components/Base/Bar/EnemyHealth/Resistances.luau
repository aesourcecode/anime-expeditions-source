local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance)
}

type Properties = {
    Resistances: Fusion.UsedAs<{ [string]: Fusion.UsedAs<number> }>,
    LayoutOrder: number?,
    [any]: any
}
local DefaultProperties: Properties = {
    LayoutOrder = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local gameResistances = Shared.GameStates.GameResistances
    local sortedTypes = scope:Computed(function(use, scope: typeof(scope))
        local resistances = use(props.Resistances) or {}
        local gameResistances = use(gameResistances) or {}
        local output = {}

        for resistanceType, resistanceAmount in resistances do
            if use(gameResistances[resistanceType]) == use(resistanceAmount) then
                continue
            end
            table.insert(output, resistanceType)
        end
        table.sort(output, function(a, b)
            local amountA = use(resistances[a]) or 0
            local amountB = use(resistances[b]) or 0
            if amountA ~= amountB then
                return amountA > amountB
            end
            return a < b
        end)
        return output
    end)
    local stableKeys = scope:StableKeys(sortedTypes)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), index: number)
        local resistanceType = scope:KeyOf(sortedTypes, index)
        local resistanceAmount = scope:KeyOf(props.Resistances, resistanceType)

        return index,
            scope:EnemyResistanceIcon({
                Size = UDim2.fromScale(1, 1),
                ResistanceType = resistanceType,
                ResistanceAmount = resistanceAmount,
                Animated = false,
                HasGlow = false,
                LayoutOrder = (props.LayoutOrder * 1000) + index,

                [Keys.TooltipPosition] = props[Keys.TooltipPosition],

                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
    end)
end
