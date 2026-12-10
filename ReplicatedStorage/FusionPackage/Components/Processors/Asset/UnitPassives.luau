local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local PassiveProcessor = require(Package.Components.Processors.Passive)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    PassiveProcessor = require(Package.Components.Processors.Passive)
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

    -- Unit Passives
    local upgradeStats = scope:KeyOf(unitStates.UpgradeInfo, upgrade)
    local unitPassiveArray = scope:Switch(props.IgnoreUpgradeRequirements)({
        Default = scope:KeyOf(upgradeStats, "Passives"),
        [true] = scope:Computed(function(use, scope: typeof(scope))
            local upgradeInfo = use(unitStates.UpgradeInfo) or {}
            local output = {}
            local dict = {}

            for _, upgradeStats in upgradeInfo do
                local passives = upgradeStats.Passives or {}
                for _, passive in passives do
                    dict[passive] = true
                end
            end
            for passive in dict do
                table.insert(output, passive)
            end
            return output
        end)
    })
    local passiveKeys = scope:Freeze(scope:StableKeys(unitPassiveArray))
    local unitPassiveStates = scope:ForPairs(passiveKeys, function(use, scope: typeof(scope), index: number)
        local passiveName = scope:KeyOf(unitPassiveArray, index)
        return index,
            table.freeze(scope:PassiveProcessor({
                Passive = passiveName,
                Source = "Unit"
            }))
    end)

    local equipmentKeys = scope:StableKeys(unitStates.Equipment, unitStates.EquipmentData)
    local equipmentPassives = scope:ForPairs(equipmentKeys, function(use, scope: typeof(scope), index: number)
        local equipmentValue = scope:KeyOf(unitStates.Equipment, index)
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
                local passives = use(states.Passives)
                local upgrade = use(upgrade)
                local output = {}

                for _, passiveStates in passives do
                    if not ignoreUpgradeRequirements then
                        local requiredUpgrade = use(passiveStates.RequiredUpgrade)
                        if requiredUpgrade and upgrade < requiredUpgrade then
                            continue
                        end
                    end

                    local overrides = use(passiveStates.Overrides) or {}
                    local unitPassiveArray = use(unitPassiveArray) or {}
                    local isAllowed = true

                    for _, requiredPassive in overrides do
                        if not table.find(unitPassiveArray, requiredPassive) then
                            isAllowed = false
                            break
                        end
                    end
                    if isAllowed then
                        table.insert(output, passiveStates)
                    end
                end
                return output
            end)
    end)

    local combinedPassiveStates = scope:Computed(function(use, scope: typeof(scope))
        local unitPassiveStates = use(unitPassiveStates)
        local equipmentPassives = use(equipmentPassives)
        local passiveArray, passiveDict = {}, {}

        for _, passiveStates in unitPassiveStates do
            local passive = use(passiveStates.Passive)
            table.insert(passiveArray, passive)
            passiveDict[passive] = passiveStates
        end

        for _, equipmentPassiveStates in equipmentPassives do
            local equipmentPassiveStates = use(equipmentPassiveStates)
            for _, passiveStates in equipmentPassiveStates do
                local passive = use(passiveStates.Passive)
                table.insert(passiveArray, passive)
                passiveDict[passive] = passiveStates
            end
        end

        -- Remove overridden passives
        for passiveName, passiveStates in passiveDict do
            local overrides = use(passiveStates.Overrides) or {}

            for _, overriddenPassive in overrides do
                if not passiveDict[overriddenPassive] then
                    continue
                end

                local index = table.find(passiveArray, overriddenPassive)
                if index then
                    table.remove(passiveArray, index)
                    passiveDict[overriddenPassive] = nil
                end
            end
        end

        local output = {}
        for _, passiveName in passiveArray do
            table.insert(output, passiveDict[passiveName])
        end
        table.sort(output, function(a, b)
            local layoutOrderA = use(a.LayoutOrder) or 0
            local layoutOrderB = use(b.LayoutOrder) or 0
            if layoutOrderA ~= layoutOrderB then
                return layoutOrderA < layoutOrderB
            end

            local passiveA = use(a.Passive) or ""
            local passiveB = use(b.Passive) or ""

            local indexA = tonumber(string.match(passiveA, "%d+")) or 0
            local indexB = tonumber(string.match(passiveB, "%d+")) or 0
            if indexA ~= indexB then
                return indexA < indexB
            end
            return passiveA < passiveB
        end)
        return output
    end)

    return combinedPassiveStates :: Fusion.UsedAs<{ [number]: PassiveProcessor.State }>
end
