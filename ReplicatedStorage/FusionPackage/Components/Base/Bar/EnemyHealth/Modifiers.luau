local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier)
}

type Properties = {
    Modifiers: Fusion.UsedAs<{ Fusion.UsedAs<string> }>,
    DisabledModifiers: Fusion.UsedAs<{ [string]: true }>?, -- shown greyed out
    LayoutOrder: number?,
    [any]: any
}
local DefaultProperties: Properties = {
    LayoutOrder = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:ForPairs(
        scope:Fallback(props.Modifiers, {}),
        function(use, scope: typeof(scope), index: number, modifier: Fusion.UsedAs<string>)
            return index,
                scope:EnemyModifierIcon({
                    Size = UDim2.fromScale(1, 1),
                    Modifier = modifier,
                    Disabled = scope:Computed(function(use)
                        local disabledModifiers = use(props.DisabledModifiers)
                        return disabledModifiers ~= nil and disabledModifiers[use(modifier)] == true
                    end),
                    Animated = false,
                    HasTooltip = true,
                    HasGlow = false,
                    LayoutOrder = (props.LayoutOrder * 1000) + index,

                    [Keys.TooltipPosition] = props[Keys.TooltipPosition],

                    [Children] = scope:New "UIAspectRatioConstraint" {}
                })
        end
    )
end
