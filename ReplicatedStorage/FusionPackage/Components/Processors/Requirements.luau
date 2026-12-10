local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local Components = {
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount)
}

type Properties = {
    Requirements: Fusion.UsedAs<{ Types.RequirementInfo }>?,
    Locked: Fusion.UsedAs<boolean>?,
    Equipped: Fusion.UsedAs<boolean>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local requirements = scope:Fallback(props.Requirements, {})
    local requirementCount = scope:Length(requirements)
    local stableKeys = scope:StableKeys(requirements)
    local countLocked = scope:Fallback(props.Locked, false)
    local countEquipped = scope:Fallback(props.Equipped, false)

    local ownedAmounts = scope:ForPairs(stableKeys, function(use, scope: typeof(scope), index: number)
        local requirementInfo = scope:KeyOf(requirements, index)
        local owned = scope:KeyOf(requirementInfo, "Owned")

        return index,
            scope:Fallback(
                owned,
                scope:AssetCount({
                    Asset = scope:KeyOf(requirements, index, "Asset"),
                    Locked = countLocked,
                    Equipped = countEquipped
                })
            )
    end)
    local sufficientCounts = scope:ForPairs(stableKeys, function(use, scope: typeof(scope), index: number)
        local requiredAmount = scope:KeyOf(requirements, index, "Amount")
        local ownedAmount = scope:KeyOf(ownedAmounts, index)

        return index,
            scope:Computed(function(use, scope: typeof(scope))
                local ownedAmount = use(use(ownedAmount)) or 0
                local requiredAmount = use(requiredAmount) or 1
                return math.floor(ownedAmount / requiredAmount)
            end)
    end)
    local sufficientStatuses = scope:ForPairs(sufficientCounts, function(
        use,
        scope: typeof(scope),
        index: number,
        sufficientCount: Fusion.UsedAs<number>
    )
        local sufficientCount = use(sufficientCount) or 0
        return index, sufficientCount > 0
    end)
    local sufficientCount = scope:Computed(function(use, scope: typeof(scope))
        local sufficientCounts = use(sufficientCounts)
        local output = math.huge

        for _, count in sufficientCounts do
            output = math.min(output, use(count))
        end
        return output
    end)
    local minAmount = scope:Computed(function(use, scope: typeof(scope))
        local sufficientCount = use(sufficientCount) or 0
        return math.min(1, sufficientCount)
    end)

    local sortedRequirements = scope:Computed(function(use, scope: typeof(scope))
        local requirements = use(requirements)
        local sufficientStatuses = use(sufficientStatuses)

        if requirements and sufficientStatuses then
            local output = table.clone(requirements)

            table.sort(output, function(a, b)
                local indexA = table.find(requirements, a)
                local indexB = table.find(requirements, b)
                local isSufficientA = sufficientStatuses[indexA]
                local isSufficientB = sufficientStatuses[indexB]

                if isSufficientA ~= isSufficientB then
                    return not isSufficientA
                end
                return indexA < indexB
            end)
            return output
        end
        return requirements
    end)
    local hasSufficientItems = scope:IsGreaterThan(sufficientCount, 0)
    local requirementsMet = scope:Computed(function(use, scope: typeof(scope))
        local sufficientStatuses = use(sufficientStatuses)
        local output = 0

        for _, hasSufficient in sufficientStatuses do
            local hasSufficient = use(hasSufficient)
            if hasSufficient then
                output += 1
            end
        end
        return output
    end)

    return {
        Requirements = requirements,
        RequirementCount = requirementCount,
        OwnedAmounts = ownedAmounts,
        SortedRequirements = sortedRequirements,
        RequirementsMet = requirementsMet,
        SufficientCount = sufficientCount,
        SufficientCounts = sufficientCounts,
        SufficientStatuses = sufficientStatuses,
        SufficientAmount = sufficientCount,
        MinAmount = minAmount,
        HasSufficient = hasSufficientItems
    }
end

export type State = typeof(processor())
return processor
