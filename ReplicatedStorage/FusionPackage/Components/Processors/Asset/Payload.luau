local Package = script:FindFirstAncestor("FusionPackage")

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
            AssetType = "Payload"
        }))
    local payloadModel = scope:AssetModel(assetStates.Asset)
    local isDefaultPayload = scope:IsEqual(assetStates.Asset, "DefaultPayload")

    return Utils.merge(assetStates, {
        -- Info
        HasPayload = assetStates.Asset,
        Model = payloadModel,
        CameraOffset = scope:AttributeOf(payloadModel, "ViewportCamera"),
        Animation = scope:ChildOf(scope:ChildOf(payloadModel, "Animations"), "Idle"),

        Owned = scope:Or(isDefaultPayload, assetStates.Owned)
    })
end

export type State = typeof(processor())
return processor
