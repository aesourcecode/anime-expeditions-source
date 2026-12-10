local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    UnitPassivesProcessor = require(Package.Components.Processors.Asset.UnitPassives),
    UnitAbilitiesProcessor = require(Package.Components.Processors.Asset.UnitAbilities),
    UnitStatusEffectsProcessor = require(Package.Components.Processors.Asset.UnitStatusEffects)
}

local AbilityProcessor = require(Package.Components.Processors.Ability)
local PassiveProcessor = require(Package.Components.Processors.Passive)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State
type Additions = {
    Passives: Fusion.UsedAs<{ PassiveProcessor.State }>,
    Abilities: Fusion.UsedAs<{ AbilityProcessor.State }>,
    StatusEffects: Fusion.UsedAs<{ [string]: any }>
}
type Properties = {
    UnitStates: UnitStates?,
    PreviousUnitStates: UnitStates?,
    CurrentAdditions: Additions?,
    PreviousAdditions: Additions?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates or {}
    local previousUnitStates = props.PreviousUnitStates or {}
    local currentAdditions = props.CurrentAdditions
    local previousAdditions = props.PreviousAdditions

    -- Passives
    local currentPassives = if currentAdditions
        then currentAdditions.Passives
        else scope:UnitPassivesProcessor({ UnitStates = unitStates })
    local previousPassives = if previousAdditions
        then previousAdditions.Passives
        else scope:UnitPassivesProcessor({ UnitStates = previousUnitStates })

    local newPassives = scope:Computed(function(use, scope: typeof(scope))
        local previousPassives = use(previousPassives)
        local output = {}

        if previousPassives then
            local currentPassives = use(currentPassives) or {}
            local previousSet, overrideSet = {}, {}

            -- Store a dict of overrides
            for _, passiveStates: PassiveProcessor.State in previousPassives do
                local overrides = use(passiveStates.Overrides) or {}
                for _, passive in overrides do
                    overrideSet[passive] = true
                end
            end
            for _, passiveStates: PassiveProcessor.State in previousPassives do
                local passive = use(passiveStates.Passive)
                previousSet[passive] = true
            end

            -- Find new passives, skipping overridden ones
            for _, passiveStates: PassiveProcessor.State in currentPassives do
                local passive = use(passiveStates.Passive)
                if previousSet[passive] or overrideSet[passive] then
                    continue
                end

                table.insert(output, passiveStates)
            end
        end
        return output
    end)
    local hasPassives = scope:IsFilled(newPassives)

    -- Abilities
    local currentAbilities = if currentAdditions
        then currentAdditions.Abilities
        else scope:UnitAbilitiesProcessor({ UnitStates = unitStates })
    local previousAbilities = if previousAdditions
        then previousAdditions.Abilities
        else scope:UnitAbilitiesProcessor({ UnitStates = previousUnitStates })

    local newAbilities = scope:Computed(function(use, scope: typeof(scope))
        local previousAbilities = use(previousAbilities)
        local output = {}

        if previousAbilities then
            local currentAbilities = use(currentAbilities) or {}
            local previousSet, overrideSet = {}, {}

            -- Store a dict of overrides
            for _, abilityStates: AbilityProcessor.State in previousAbilities do
                local overrides = use(abilityStates.Overrides) or {}
                for _, ability in overrides do
                    overrideSet[ability] = true
                end
            end
            for _, abilityStates: AbilityProcessor.State in previousAbilities do
                local ability = use(abilityStates.Ability)
                previousSet[ability] = true
            end

            -- Find new abilities, skipping overridden ones
            for _, abilityStates: AbilityProcessor.State in currentAbilities do
                local ability = use(abilityStates.Ability)
                if previousSet[ability] or overrideSet[ability] then
                    continue
                end

                table.insert(output, abilityStates)
            end
        end
        return output
    end)
    local hasAbilities = scope:IsFilled(newAbilities)

    -- Status Effects
    local previousStatusEffects = if previousAdditions
        then previousAdditions.StatusEffects
        else scope:UnitStatusEffectsProcessor(previousUnitStates)
    local nextStatusEffects = if currentAdditions
        then currentAdditions.StatusEffects
        else scope:UnitStatusEffectsProcessor(unitStates)

    local newStatusEffects = scope:Computed(function(use, scope: typeof(scope))
        local previousEffects = use(previousStatusEffects)
        local output = {}

        if previousEffects then
            local currentEffects = use(nextStatusEffects) or {}
            local previousSet = {}

            for _, effectStates in previousEffects do
                local statusEffect = use(effectStates.StatusEffect)
                previousSet[statusEffect] = true
            end
            for _, effectStates in currentEffects do
                local statusEffect = use(effectStates.StatusEffect)
                if not previousSet[statusEffect] then
                    table.insert(output, effectStates)
                end
            end
        end
        return output
    end)
    local hasStatusEffects = scope:IsFilled(newStatusEffects)

    local newSkill = scope:Computed(function(use, scope: typeof(scope))
        if use(previousUnitStates.SkillName) ~= use(unitStates.SkillName) then
            return use(unitStates.SkillDisplayName)
        end
    end)
    local hasNewSkill = scope:IsValid(newSkill)

    local gradient = scope:Computed(function(use, scope: typeof(scope))
        if use(hasAbilities) then
            return Colors.Gradients.Purple
        end
        if use(hasPassives) then
            return Colors.Gradients.BrightBlue
        end
        if use(hasNewSkill) then
            return Colors.Gradients.AbilityYellow
        end
        if use(hasStatusEffects) then
            return Colors.Gradients.Cyan
        end
        return Colors.Gradients.Green
    end)

    return {
        Passives = newPassives,
        Abilities = newAbilities,
        StatusEffects = newStatusEffects,
        NewSkill = newSkill,
        Gradient = gradient,

        HasPassives = hasPassives,
        HasAbilities = hasAbilities,
        HasStatusEffects = hasStatusEffects,
        HasNewSkill = hasNewSkill
    }
end

export type State = typeof(processor())
return processor
