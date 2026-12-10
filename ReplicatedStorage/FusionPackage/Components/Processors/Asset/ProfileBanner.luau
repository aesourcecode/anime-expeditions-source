local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

type Properties = {
    Asset: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?,
    PlayerData: Fusion.UsedAs<{}>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "ProfileBanner"
        }))

    return Utils.merge(assetStates, {
        Image = assetStates.Icon
    })
end

export type State = typeof(processor())
return processor
