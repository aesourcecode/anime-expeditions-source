local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local AssetViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Asset)
local Components = {
    AssetViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Asset),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

export type Properties = AssetViewportModel.Properties & {
    Asset: Fusion.UsedAs<string>?,
    AssetStates: AssetDataProcessor.State?,
    Scale: Fusion.UsedAs<number>?,
    MaxScale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    RarityAuraEnabled: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local assetStates = props.AssetStates or scope:AssetDataProcessor(props)
    local equipmentStates = scope:EquipmentProcessor({
        AssetStates = assetStates
    })

    return scope:AssetViewportModel(Utils.merge(props, {
        AssetStates = equipmentStates
    }))
end
