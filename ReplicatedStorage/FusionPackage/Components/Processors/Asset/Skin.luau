local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Skin"
        }))

    -- Blessing
    local playerCosmeticData = scope:KeyOf(Dependencies.PlayerData, "CosmeticData")
    local isCosmeticEquipped = scope:Computed(function(use, scope: typeof(scope))
        local playerCosmeticData = use(playerCosmeticData) or {}
        local skinId = use(props.ID)

        for _, equippedId in playerCosmeticData do
            if equippedId == skinId then
                return true
            end
        end
        return false
    end)

    local transformedAsset = scope:Fallback(props.Transformation, assetStates.Asset)
    return Utils.merge(assetStates, {
        Model = scope:AssetModel(transformedAsset),
        CosmeticEquipped = isCosmeticEquipped
    })
end

export type State = typeof(processor())
return processor
