local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local Components = {
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    AssetFolder = require(Package.Components.Processors.Asset.AssetFolder),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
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

    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local assetFolder = scope:AssetFolder(assetStates.Asset)
    local rodModel = scope:ChildOf(assetFolder, "Rod")
    local cameraOffset = scope:AttributeOf(rodModel, "ViewportCamera")

    return scope:ModelDisplay(Utils.merge(
        props,
        {
            Size = UDim2.fromScale(2, 2),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            CameraDistance = props.CameraDistance,
            RotationOffset = 0,
            Model = rodModel,
            ModelOffset = assetStates.ModelOffset,
            CameraOffset = cameraOffset
        } :: Properties
    ))
end
