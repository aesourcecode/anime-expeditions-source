local SoundService = game:GetService("SoundService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Music"
        }))
    local sound = scope:ChildOf(SoundService, assetStates.Asset, true)

    return Utils.merge(assetStates, {
        Sound = sound,
        TimeLength = scope:PropertyOf(sound, "TimeLength"),
        IsPlaying = scope:AttributeOf(sound, "Playing")
    })
end

export type State = typeof(processor())
return processor
