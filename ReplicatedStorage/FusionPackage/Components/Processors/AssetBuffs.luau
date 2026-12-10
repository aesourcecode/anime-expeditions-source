local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

local function processor(scope: Fusion.Scope, mapStates: MapProcessor.State)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Asset Buffs
    local assetBuffs = scope:Computed(function(use)
        local rawBuffs = use(mapStates.AssetBuffs) or {}
        return Dependencies.Information:GetAssetBuffs(rawBuffs)
    end)
    local hotbarSlots = scope:KeyOf(Dependencies.HotbarState, "Slots")
    local hotbarAssets = scope:ForPairs(
        scope:StableKeys(hotbarSlots),
        function(use, scope: typeof(scope), slotIndex: string)
            local unitAssetStates = scope:AssetDataProcessor({
                ID = scope:KeyOf(hotbarSlots, slotIndex, "ID"),
                AssetType = "Unit"
            })
            local skinId = scope:KeyOf(unitAssetStates.Data, "Skin")
            local skinAssetStates = scope:AssetDataProcessor({
                ID = skinId,
                AssetType = "Skin"
            })

            return slotIndex,
                {
                    unitAssetStates.Asset,
                    skinAssetStates.Asset
                }
        end
    )
    local possibleRewardAssetBuffs = scope:Computed(function(use, scope: typeof(scope))
        local assetBuffs = use(assetBuffs) or {}
        local output = {}

        for _, buffs in assetBuffs do
            for _, buffData in buffs do
                if string.sub(buffData.Stat, 1, 6) == "Asset_" then
                    output[string.sub(buffData.Stat, 7)] = true
                end
            end
        end
        return output
    end)
    local possibleAssetBuffs = scope:Computed(function(use, scope: typeof(scope))
        local assetBuffs = use(assetBuffs) or {}
        local output = {}

        for _, buffs in assetBuffs do
            for _, buffData in buffs do
                if buffData.Unit then
                    continue
                end
                output[buffData.Stat] = true
            end
        end
        return output
    end)
    local maxStats = scope:Computed(function(use, scope: typeof(scope))
        local assetBuffs = use(assetBuffs) or {}
        local output = {}

        for _, buffs in assetBuffs do
            for _, buff in buffs do
                if buff.MaxValue then
                    output[buff.Stat] = buff.MaxValue
                end
            end
        end
        return output
    end)

    local activeAssetBuffs = scope:Computed(function(use, scope: typeof(scope))
        local assetBuffs = use(assetBuffs) or {}
        local hotbarAssets = use(hotbarAssets)
        local output = {}

        for _, assets in hotbarAssets do
            for _, assetName in assets do
                local assetName = use(assetName)
                if not assetName then
                    continue
                end

                output[assetName] = assetBuffs[assetName]
            end
        end
        return output
    end)
    local activeBuffArray = scope:Computed(function(use, scope: typeof(scope))
        local activeAssetBuffs = use(activeAssetBuffs)
        local output = {}

        for _, buffs in activeAssetBuffs do
            for _, buff in buffs do
                table.insert(output, buff)
            end
        end
        return output
    end)
    local calculatedStats = scope:Computed(function(use, scope: typeof(scope))
        local possibleAssetBuffs = use(possibleAssetBuffs)
        local output = {}

        for statName in possibleAssetBuffs do
            local calculatedValue = Actions.GetCalculatedStatFromData(statName, 1, {
                Buffs = use(activeBuffArray),
                Decimals = 2
            })

            output[statName] = calculatedValue - 1
        end
        return output
    end)
    local buffedRewards = scope:Output(Actions.GetBuffedRewardEntries, mapStates.Rewards, activeBuffArray)

    return {
        AssetBuffs = assetBuffs,
        HotbarSlots = hotbarSlots,
        HotbarAssets = hotbarAssets,
        PossibleRewardAssetBuffs = possibleRewardAssetBuffs,
        PossibleAssetBuffs = possibleAssetBuffs,
        MaxStats = maxStats,

        ActiveAssetBuffs = activeAssetBuffs,
        ActiveBuffArray = activeBuffArray,
        CalculatedStats = calculatedStats,
        BuffedRewards = buffedRewards
    }
end

export type State = typeof(processor())
return processor
