local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Presentation = require(Package.Content.EquipmentPresentation)
local Components = {
    PassiveProcessor = require(Package.Components.Processors.Passive)
}

type Properties = {
    GameData: Fusion.UsedAs<{
        Passives: Fusion.UsedAs<{
            [string]: { number }
        }>
    }>,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local passives = scope:KeyOf(props.GameData, "Passives")
    local stableKeys = scope:Freeze(scope:StableKeys(passives))
    local equipmentData = scope:KeyOf(props.GameData, "EquipmentData")
    local equipmentPassiveRolls = scope:Computed(function(use, scope: typeof(scope))
        local equipmentData = use(equipmentData) or {}
        local output = {}

        for _, equipment in equipmentData do
            if typeof(equipment) ~= "table" then
                continue
            end

            local equipmentPassives = Dependencies.Information.Equipment:GetPassives(equipment)
            local passiveData = if typeof(equipment.Passives) == "table" then equipment.Passives else {}

            for index, passiveName in equipmentPassives do
                output[passiveName] = output[passiveName] or (passiveData[index] and passiveData[index].Values)
            end
        end
        return output
    end)

    local equipmentPassiveGradients = scope:Computed(function(use)
        local output = {}
        for _, equipment in use(equipmentData) or {} do
            if typeof(equipment) ~= "table" then
                continue
            end
            local appearance = Presentation.Get(equipment.Asset)
            if not appearance then
                continue
            end
            for _, passiveName in Dependencies.Information.Equipment:GetPassives(equipment) do
                output[passiveName] = appearance.PassiveGradient
            end
        end
        return output
    end)

    local passiveStateDict = scope:ForPairs(stableKeys, function(use, scope: typeof(scope), name: string)
        return name,
            table.freeze(scope:PassiveProcessor({
                Passive = name,
                GlowGradient = scope:KeyOf(equipmentPassiveGradients, name),
                Values = scope:KeyOf(equipmentPassiveRolls, name),
                ParameterValues = scope:KeyOf(passives, name)
            }))
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local passiveStateDict = use(passiveStateDict) or {}
        local output = {}

        for name, passiveStates in passiveStateDict do
            table.insert(output, passiveStates)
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
end
