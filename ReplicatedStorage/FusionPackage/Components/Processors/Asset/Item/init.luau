local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local DescriptionFallbacks = require(script.DescriptionFallbacks)

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Item"
        }))

    return Utils.merge(assetStates, {
        -- Info
        Description = scope:Computed(function(use)
            local description = use(assetStates.Description)
            if type(description) == "string" and description:match("%S") then
                return description
            end
            return DescriptionFallbacks[use(assetStates.Asset)] or description
        end),
        Exp = scope:KeyOf(assetStates.Info, "EXP"),
        Usable = scope:Fallback(
            scope:KeyOf(assetStates.Info, "Usable"),
            scope:KeyOf(Dependencies.Information.UsableSubTypes, assetStates.SubType)
        ),
        TextGradient = assetStates.AssetGradient
    })
end

export type State = typeof(processor())
return processor
