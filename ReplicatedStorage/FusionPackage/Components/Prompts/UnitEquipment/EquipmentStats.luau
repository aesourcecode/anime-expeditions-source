local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local Components = {
    Block = require(Package.Components.Base.Block),
    EquipmentStatLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.StatLabel),
    EquipmentPassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    EquipmentAbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

type Properties = EquipmentProcessor.Properties & {
    EquipmentStates: EquipmentProcessor.State?,
    PreviewRange: boolean?,
    DisplayQuality: boolean?,
    Padding: Fusion.UsedAs<UDim>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local equipmentStates: EquipmentProcessor.State = props.EquipmentStates or scope:EquipmentProcessor(props)

    return scope:Block({
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        FillDirection = Enum.FillDirection.Vertical,
        Padding = props.Padding or UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            props[Children],

            Stats = scope:Computed(function(use, scope: typeof(scope))
                if use(equipmentStates.HasStats) then
                    return scope:ForPairs(
                        scope:StableKeys(equipmentStates.Stats),
                        function(use, scope: typeof(scope), index: number)
                            return index,
                                scope:EquipmentStatLabel({
                                    EquipmentStates = equipmentStates,
                                    StatIndex = index,
                                    LayoutOrder = index * 10
                                })
                        end
                    )
                end
            end),
            Passives = scope:Computed(function(use, scope: typeof(scope))
                if use(equipmentStates.HasPassives) then
                    return scope:ForPairs(
                        equipmentStates.Passives,
                        function(use, scope: typeof(scope), index: number, passiveStates)
                            return index,
                                scope:EquipmentPassiveLabel({
                                    PassiveStates = passiveStates,
                                    HideSourceLabel = true,
                                    LayoutOrder = index * 10 + 1000
                                })
                        end
                    )
                end
            end),
            Abilities = scope:Computed(function(use, scope: typeof(scope))
                if use(equipmentStates.HasAbilities) then
                    return scope:ForPairs(
                        equipmentStates.Abilities,
                        function(use, scope: typeof(scope), index: number, abilityStates)
                            return index,
                                scope:EquipmentAbilityLabel({
                                    AbilityStates = abilityStates,
                                    LayoutOrder = index * 10 + 2000
                                })
                        end
                    )
                end
            end)
        }
    })
end
