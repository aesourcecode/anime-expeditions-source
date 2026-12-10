local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)
local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Properties = ViewportModel.Properties & {
    AssetStates: AssetInfoProcessor.State?,
    Scale: Fusion.UsedAs<number>?,
    MaxScale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    RarityAuraEnabled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(600, 600),
    Distance = 5.5,
    Scale = 0.1,
    MaxScale = 0.1,
    RarityAuraEnabled = true,
    ReverseCameraFacing = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates = props.AssetInfoProcessor or scope:AssetInfoProcessor(props.Asset)
    local assetModel = scope:AssetModel(assetStates.Asset)
    local cameraOffset = scope:AttributeOf(assetModel, "ViewportCamera")

    return scope:ViewportModel(Utils.merge(props, {
        Model = assetModel,
        Animation = assetStates.Animation,
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(props.MaxScale) or use(props.Scale)
            return distance * scale
        end),

        Offset = props.Offset,
        ViewportOffset = props.ViewportOffset or assetStates.ViewportOffset,
        CameraOffset = props.CameraOffset or cameraOffset,
        CameraFOV = props.CameraFOV or assetStates.CameraFOV,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = scope:RarityAura({
                    Rarity = assetStates.Rarity,
                    Scale = 1,
                    WeldTo = model,
                    Disabled = scope:Not(props.RarityAuraEnabled)
                })
            }
            scope:ScaleVFX(model, props.Scale)

            if props.OnModelCreated then
                props.OnModelCreated(scope, model)
            end
        end
    }))
end
