local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local Components = {
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
}

export type Properties = ModelDisplay.Properties & {
    AssetStates: AssetDataProcessor.State?,
    EnemyStates: EnemyProcessor.State?,
    Asset: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?
}
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local enemyStates: EnemyProcessor.State = props.EnemyStates or scope:EnemyProcessor(props)

    return scope:ModelDisplay(Utils.merge(
        props,
        {
            Size = UDim2.fromScale(1.6, 1.6),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Model = enemyStates.Model,
            FitModel = enemyStates.AutoFrame,
            FitModelScale = scope:Fallback(props.FitModelScale, 1 / 1.6),
            Animation = enemyStates.Animation,
            CameraOffset = scope:Computed(function(use)
                local cameraOffset = use(enemyStates.CameraOffset) or Vector3.zero
                return cameraOffset + Vector3.new(0, 1.45, -3.75)
            end),
            ModelOffset = enemyStates.ViewportOffset
        } :: Properties
    ))
end
