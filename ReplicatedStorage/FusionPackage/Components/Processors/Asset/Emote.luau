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
            AssetType = "Emote"
        }))
    local emoteAssets = scope:AssetModel(assetStates.Asset)
    local dunkIdle = scope:DescendantOf(emoteAssets, "#Animations > #Attack > Animation#Idle")
    local defaultAnimation = scope:DescendantOf(emoteAssets, "#Animations >> Animation#Idle, #Animations >> Animation")

    return Utils.merge(assetStates, {
        PreviewAssets = emoteAssets,
        Animation = scope:Computed(function(use)
            if use(assetStates.Asset) == "DunkEmote" then
                return use(dunkIdle) or use(defaultAnimation)
            end
            return use(defaultAnimation)
        end)
    })
end

export type State = typeof(processor())
return processor
