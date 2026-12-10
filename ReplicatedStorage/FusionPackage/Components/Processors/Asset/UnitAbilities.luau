local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local AbilityProcessor = require(Package.Components.Processors.Ability)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    AbilityProcessor = require(Package.Components.Processors.Ability)
}

type Properties = UnitProcessor.Properties & {
    UnitStates: UnitProcessor.State?,
    IgnoreUpgradeRequirements: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local unitStates: UnitProcessor.State = props.UnitStates or scope:UnitProcessor(props)
    local upgrade = scope:Computed(function(use, scope: typeof(scope))
        local upgradeOffset = use(unitStates.UpgradeOffset) or 0
        local upgrade = use(unitStates.Upgrade) or 0
        return upgrade + upgradeOffset
    end)

    -- Unit Abilities
    local upgradeStats = scope:KeyOf(unitStates.UpgradeInfo, upgrade)
    local unitAbilityArray = scope:Switch(props.IgnoreUpgradeRequirements)({
        Default = scope:KeyOf(upgradeStats, "Abilities"),
        [true] = scope:Computed(function(use, scope: typeof(scope))
            local upgradeInfo = use(unitStates.UpgradeInfo) or {}
            local output = {}
            local dict = {}

            for _, upgradeStats in upgradeInfo do
                local abilities = upgradeStats.Abilities or {}
                for _, ability in abilities do
                    dict[ability] = true
                end
            end
            for ability in dict do
                table.insert(output, ability)
            end
            return output
        end)
    })

    local stableAbilityKeys = scope:Freeze(scope:StableKeys(unitAbilityArray))
    local unitAbilityStates = scope:ForPairs(stableAbilityKeys, function(use, scope: typeof(scope), index: number)
        local abilityName = scope:KeyOf(unitAbilityArray, index)

        return index,
            table.freeze(scope:AbilityProcessor({
                Ability = abilityName,
                Source = "Unit"
            }))
    end)

    local equipmentKeys = scope:StableKeys(unitStates.Equipment, unitStates.EquipmentData)
    local equipmentAbilities = scope:ForPairs(equipmentKeys, function(use, scope: typeof(scope), index: number)
        local equipmentValue =
            scope:Fallback(scope:KeyOf(unitStates.Equipment, index), scope:KeyOf(unitStates.EquipmentData, index))
        local states = scope:EquipmentProcessor({
            ID = scope:Computed(function(use)
                local equipmentValue = use(equipmentValue)
                if typeof(equipmentValue) ~= "table" then
                    return equipmentValue
                end
            end),
            Data = scope:Computed(function(use)
                local equipmentValue = use(equipmentValue)
                if typeof(equipmentValue) == "table" then
                    return equipmentValue
                end
            end)
        })

        return index,
            scope:Computed(function(use, scope: typeof(scope))
                local ignoreUpgradeRequirements = use(props.IgnoreUpgradeRequirements)
                local abilities = use(states.Abilities)

                local upgrade = use(upgrade)
                local output = {}

                for _, abilityStates in abilities do
                    if not ignoreUpgradeRequirements then
                        local requiredUpgrade = use(abilityStates.RequiredUpgrade)
                        if requiredUpgrade and upgrade < requiredUpgrade then
                            continue
                        end
                    end

                    local overrides = use(abilityStates.Overrides) or {}
                    local unitAbilityArray = use(unitAbilityArray) or {}
                    local isAllowed = true

                    for _, requiredAbility in overrides do
                        if not table.find(unitAbilityArray, requiredAbility) then
                            isAllowed = false
                            break
                        end
                    end
                    if isAllowed then
                        table.insert(output, abilityStates)
                    end
                end
                return output
            end)
    end)

    local combinedAbilityStates = scope:Computed(function(use, scope: typeof(scope))
        local unitAbilityStates = use(unitAbilityStates)
        local equipmentAbilities = use(equipmentAbilities)
        local abilityArray, abilityDict = {}, {}

        for _, abilityStates in unitAbilityStates do
            local ability = use(abilityStates.Ability)
            table.insert(abilityArray, ability)
            abilityDict[ability] = abilityStates
        end
        for _, equipmentAbilityStates in equipmentAbilities do
            local equipmentAbilityStates = use(equipmentAbilityStates)
            for _, abilityStates in equipmentAbilityStates do
                local ability = use(abilityStates.Ability)
                table.insert(abilityArray, ability)
                abilityDict[ability] = abilityStates
            end
        end

        -- Remove overridden Abilities
        for abilityName, abilityStates in abilityDict do
            local overrides = use(abilityStates.Overrides) or {}

            for _, overriddenAbility in overrides do
                if not abilityDict[overriddenAbility] then
                    continue
                end

                local index = table.find(abilityArray, overriddenAbility)
                if index then
                    table.remove(abilityArray, index)
                    abilityDict[overriddenAbility] = nil
                end
            end
        end

        local output = {}
        for _, abilityName in abilityArray do
            table.insert(output, abilityDict[abilityName])
        end
        table.sort(output, function(a, b)
            local layoutOrderA = use(a.LayoutOrder) or 0
            local layoutOrderB = use(b.LayoutOrder) or 0
            if layoutOrderA ~= layoutOrderB then
                return layoutOrderA < layoutOrderB
            end

            local abilityA = use(a.Ability) or ""
            local abilityB = use(b.Ability) or ""

            local indexA = tonumber(string.match(abilityA, "%d+")) or 0
            local indexB = tonumber(string.match(abilityB, "%d+")) or 0
            if indexA ~= indexB then
                return indexA < indexB
            end
            return abilityA < abilityB
        end)
        return table.freeze(output)
    end)

    return combinedAbilityStates :: Fusion.UsedAs<{ [number]: AbilityProcessor.State }>
end
