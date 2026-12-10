local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Pin: RecipePins.Pin,
    Recipe: { Requirements: { any } },
    PlayerSource: any?,
    Information: any?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local playerSource = props.PlayerSource or ClientData.Player
    local information = props.Information or Dependencies.Information
    local player = playerSource:View(scope)
    local pin = props.Pin
    local requirements = props.Recipe.Requirements
    local amounts, uniquePools, uniqueGoals, uniqueIndices = {}, {}, {}, {}
    local primaryAmount
    local memberships = {}

    -- Stackable materials subscribe directly to Amount; unique copies subscribe to
    -- identity and eligibility leaves. EXP, damage, stats and unrelated items do no work.
    local function candidate(view, requirement, primary)
        local paths = { "Asset", "InTrainingGrounds" }
        if not primary then
            for _, field in { "Locked", "ForceLocked", "Favorited", "Equipped" } do
                table.insert(paths, field)
            end
        end
        local requiredFields = {}
        for field in requirement.RequiredData or {} do
            table.insert(requiredFields, field)
        end
        table.sort(requiredFields)
        for _, field in requiredFields do
            table.insert(paths, field)
        end

        return view:Select(paths, function(asset, inTraining, ...)
            if asset ~= requirement.Asset or inTraining then
                return false
            end
            local values = { ... }
            local offset = if primary then 0 else 4
            for index = 1, offset do
                if values[index] then
                    return false
                end
            end
            for index, field in requiredFields do
                if values[index + offset] ~= requirement.RequiredData[field] then
                    return false
                end
            end
            return true
        end)
    end

    for index, requirement in requirements do
        local assetType = information:GetAssetType(requirement.Asset)
        local typeInfo = information.AssetTypes[assetType] or {}
        local dataKey = typeInfo.DataKey
        local goal = (requirement.Amount or 1) * (pin.Amount or 1)
        local isPrimary = pin.Kind == "Evolution" and index == 1 and assetType == "Unit"

        if isPrimary then
            local primary = playerSource:View(scope, { "UnitData", pin.UnitID })
            primaryAmount = scope:Switch(candidate(primary, requirement, true))({
                [false] = 0,
                [true] = 1
            })
            goal -= 1
        end

        if not dataKey then
            amounts[index] = 0
        elseif typeInfo.Stackable then
            amounts[index] = scope:Fallback(player:Value({ dataKey, requirement.Asset, "Amount" }), 0)
        elseif goal > 0 then
            local membership = memberships[dataKey]
            if not membership then
                membership = player:Keys({ dataKey })
                memberships[dataKey] = membership
            end
            local candidates = scope:ForPairs(membership, function(use, scope, id)
                if pin.Kind == "Evolution" and dataKey == "UnitData" and id == pin.UnitID then
                    return id, false
                end
                local view = playerSource:View(scope, { dataKey, id })
                local asset = view:Value("Asset")
                return id,
                    scope:Computed(function(use, scope)
                        if use(asset) ~= requirement.Asset then
                            return false
                        end
                        -- Allocate eligibility subscriptions only for matching assets.
                        return candidate(playerSource:View(scope, { dataKey, id }), requirement, false)
                    end)
            end)
            table.insert(
                uniquePools,
                scope:Computed(function(use)
                    local output = {}
                    for id, available in use(candidates) do
                        if use(use(available)) == true then
                            output[`{#dataKey}:{dataKey}:{id}`] = true
                        end
                    end
                    return output
                end)
            )
            table.insert(uniqueGoals, goal)
            table.insert(uniqueIndices, index)
        else
            amounts[index] = primaryAmount or 0
        end
    end

    local uniqueCounts = scope:Computed(function(use)
        local pools = {}
        for index, pool in uniquePools do
            pools[index] = use(pool)
        end
        return RecipePins.Allocate(pools, uniqueGoals)
    end)
    for poolIndex, requirementIndex in uniqueIndices do
        amounts[requirementIndex] = scope:Computed(function(use)
            local amount = use(uniqueCounts)[poolIndex] or 0
            if requirementIndex == 1 and primaryAmount then
                amount += use(primaryAmount)
            end
            return amount
        end)
    end

    local ready = scope:Computed(function(use)
        for index, requirement in requirements do
            local goal = (requirement.Amount or 1) * (pin.Amount or 1)
            if (use(amounts[index]) or 0) < goal then
                return false
            end
        end
        return #requirements > 0
    end)
    return { Requirements = requirements, OwnedAmounts = amounts, Ready = ready }
end
