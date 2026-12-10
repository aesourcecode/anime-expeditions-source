local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    AbilityProcessor = require(Package.Components.Processors.Ability)
}

type Properties = {
    GameData: Fusion.UsedAs<{
        Abilities: Fusion.UsedAs<{
            [string]: { number }
        }>
    }>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local abilities = scope:KeyOf(props.GameData, "Abilities")
    local stableKeys = scope:Freeze(scope:StableKeys(abilities))

    local abilityStateDict = scope:ForPairs(stableKeys, function(use, scope: typeof(scope), name: string)
        return name,
            table.freeze(scope:AbilityProcessor({
                Ability = name,
                RemainingUses = scope:KeyOf(props.GameData, "AbilityUses", name),
                ParameterValues = scope:KeyOf(abilities, name),
                GameUnitID = scope:KeyOf(props.GameData, "ID"),
                GamePlayerID = scope:KeyOf(props.GameData, "GamePlayerID"),
                GameID = scope:KeyOf(props.GameData, "GameID")
            }))
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local abilityStateDict = use(abilityStateDict) or {}
        local output = {}

        for name, abilityStates in abilityStateDict do
            table.insert(output, abilityStates)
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

        return output
    end)
end
