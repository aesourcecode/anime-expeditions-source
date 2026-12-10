local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    PassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    AbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel)
}

type Properties = StyledBlock.Properties & {
    Passives: Fusion.UsedAs<{}>,
    Abilities: Fusion.UsedAs<{}>,
    UnitStates: UnitProcessor.State?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Passives = scope:ForPairs(
                scope:Fallback(props.Passives, {}),
                function(use, scope: typeof(scope), index: number, passiveStates)
                    return index,
                        scope:PassiveLabel({
                            PassiveStates = passiveStates,
                            UnitStates = props.UnitStates,
                            Animated = true,
                            LayoutOrder = index + 1000
                        })
                end
            ),
            Abilities = scope:ForPairs(
                scope:Fallback(props.Abilities, {}),
                function(use, scope: typeof(scope), index: number, abilityStates)
                    return index,
                        scope:AbilityLabel({
                            AbilityStates = abilityStates,
                            UnitStates = props.UnitStates,
                            Animated = true,
                            LayoutOrder = index + 2000
                        })
                end
            )
        }
    }))
end
