local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local Components = {
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    PayloadProcessor = require(Package.Components.Processors.Asset.Payload)
}

export type Properties = ModelDisplay.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?
}
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local assetStates = scope:PayloadProcessor(props)

    return scope:ModelDisplay(Utils.merge(
        props,
        {
            Size = UDim2.fromScale(1.5, 1.5),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            CameraDistance = scope:Computed(function(use, scope: typeof(scope))
                local cameraDistance = use(props.CameraDistance) or 10
                return cameraDistance * (4 / 10)
            end),
            RotationOffset = 0,
            Model = assetStates.Model,
            ModelOffset = assetStates.ModelOffset,
            CameraOffset = assetStates.CameraOffset,
            Animation = assetStates.Animation
        } :: Properties
    ))
end
