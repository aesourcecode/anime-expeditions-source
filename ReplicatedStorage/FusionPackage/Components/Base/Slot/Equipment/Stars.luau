local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local AbilityProcessor = require(Package.Components.Processors.Ability)
local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local PassiveProcessor = require(Package.Components.Processors.Passive)
local Components = {
    DarkTag = require(Package.Components.Labels.DarkTag),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ThrottledModel = require(Package.Components.Base.ThrottledModel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    RarityStar = require(Package.Components.Decals.RarityStar),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

type Properties = {
    EquipmentStates: EquipmentProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local equipmentStates = props.EquipmentStates

    local starCount = scope:Length(props.Input, true)
    local starTable = scope:Computed(function(use, scope: typeof(scope))
        local starCount = use(starCount)
        return table.create(starCount, true)
    end)

    return {
        Stats = scope:ForPairs(equipmentStates.RandomizedStats, function(use, scope: typeof(scope), index: number)
            return index,
                scope:RarityStar({
                    Size = UDim2.fromOffset(20, 20),
                    Icon = Images.Icons_26px.Dice,
                    Gradient = scope:KeyOf(equipmentStates.Gradients, index),
                    Animated = false,
                    LayoutOrder = index
                })
        end),
        Passives = scope:ForPairs(equipmentStates.Passives, function(
            use,
            scope: typeof(scope),
            index: number,
            passiveStates: PassiveProcessor.State
        )
            return index,
                scope:Computed(function(use, scope: typeof(scope))
                    if use(passiveStates.HasRandomizedParameters) then
                        return scope:RarityStar({
                            Size = UDim2.fromOffset(20, 20),
                            Icon = Images.Icons_26px.Dice,
                            Gradient = passiveStates.Gradient,
                            Animated = false,
                            LayoutOrder = 100 + index
                        })
                    end
                end)
        end),
        Abilities = scope:ForPairs(equipmentStates.Abilities, function(
            use,
            scope: typeof(scope),
            index: number,
            abilityStates: AbilityProcessor.State
        )
            return index,
                scope:Computed(function(use, scope: typeof(scope))
                    if use(abilityStates.HasRandomizedParameters) then
                        return scope:RarityStar({
                            Size = UDim2.fromOffset(20, 20),
                            Icon = Images.Icons_26px.Dice,
                            Gradient = abilityStates.Gradient,
                            Animated = false,
                            LayoutOrder = 100 + index
                        })
                    end
                end)
        end)
    }
end
