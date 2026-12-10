local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Image = require(Package.Components.Base.Image)
local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local Components = {
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    DefaultIcon = require(Package.Components.Icons.AssetIcon.Default),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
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

    local itemStates: ItemProcessor.State = scope:ItemProcessor(props)

    return scope:DefaultIcon(Utils.merge(
        props,
        {
            AssetStates = itemStates,
            ImageGradient = scope:Flatten(scope:Computed(function(use, scope: typeof(scope))
                local subType = use(itemStates.SubType)
                if subType == "AOEColor" then
                    return scope:ScrollingGradient({
                        ColorSequence = itemStates.AssetGradient,
                        Keypoints = 5
                    })
                end
            end)),
            GradientRotation = 45
        } :: Image.Properties
    ))
end
