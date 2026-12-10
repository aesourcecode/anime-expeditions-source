local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    TraitIcon = require(Package.Components.Icons.Trait),
    TitleIcon = require(Package.Components.Icons.AssetIcon.Title),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
}

export type Properties = Image.Properties & {
    AssetStates: AssetDataProcessor.State,
    Asset: Fusion.UsedAs<string?>,
    Shining: Fusion.UsedAs<boolean>?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?
}
local DefaultProperties = {
    ScaleType = Enum.ScaleType.Fit,
    ImageTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local fishingStates: FishingProcessor.State = Shared.FishingStates or scope:FishingProcessor()
    local titleStates = scope:TitleProcessor({ Asset = fishingStates.Title })

    return scope:TitleIcon(Utils.merge(
        props,
        {
            AssetStates = titleStates,
            TitleStates = titleStates
        } :: Image.Properties
    ))
end
