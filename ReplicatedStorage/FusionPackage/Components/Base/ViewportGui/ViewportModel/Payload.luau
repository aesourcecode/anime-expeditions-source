local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PayloadProcessor = require(Package.Components.Processors.Asset.Payload)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)
local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    PayloadProcessor = require(Package.Components.Processors.Asset.Payload),
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Properties = PayloadProcessor.Properties & ViewportModel.Properties & {
    PayloadStates: PayloadProcessor.State?,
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
    local payloadStates = props.PayloadStates or scope:PayloadProcessor(props)

    -- Auto adjust scale cause payloads are much larger than other assets
    local scale = scope:Computed(function(use)
        local scale = use(props.Scale) or DefaultProperties.Scale
        return scale * 0.5
    end)
    local maxScale = scope:Computed(function(use)
        local maxScale = use(props.MaxScale) or use(props.Scale) or DefaultProperties.Scale
        return maxScale * 0.5
    end)

    return scope:ViewportModel(Utils.merge(props, {
        Model = payloadStates.Model,
        Animation = payloadStates.Animation,
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(maxScale) or use(scale)
            return distance * scale
        end),

        Scale = scale,
        MaxScale = maxScale,

        Offset = props.Offset,
        ViewportOffset = props.ViewportOffset or payloadStates.ViewportOffset,
        CameraOffset = props.CameraOffset or payloadStates.CameraOffset,
        CameraFOV = props.CameraFOV or payloadStates.CameraFOV,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = scope:RarityAura({
                    Rarity = payloadStates.Rarity,
                    Scale = 6,
                    WeldTo = model,
                    Disabled = scope:Not(props.RarityAuraEnabled)
                })
            }
            scope:ScaleVFX(model, peek(scale))

            if props.OnModelCreated then
                props.OnModelCreated(scope, model)
            end
        end
    }))
end
