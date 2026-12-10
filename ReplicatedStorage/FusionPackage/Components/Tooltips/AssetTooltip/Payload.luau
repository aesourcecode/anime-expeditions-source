local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local PayloadProcessor = require(Package.Components.Processors.Asset.Payload)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ModelPreview = require(Package.Components.Tooltips.Styling.ModelPreview),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    PayloadProcessor = require(Package.Components.Processors.Asset.Payload)
}

type Properties = BaseTooltip.Properties & {
    PayloadStates: PayloadProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local payloadStates: PayloadProcessor.State = props.PayloadStates or scope:PayloadProcessor(props)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = payloadStates.Name,
        Subtitle = scope:Output(string.format, "%s Payload", payloadStates.Rarity),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = payloadStates.Gradient
        }),
        Description = payloadStates.Description,
        Gradient = payloadStates.Gradient,

        Content = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.HidePreview) then
                return {
                    scope:ModelPreview({
                        Model = payloadStates.Model,
                        Animation = payloadStates.Animation,
                        CameraDistance = 1,
                        RotationOffset = 0,
                        CameraOffset = payloadStates.CameraOffset,
                        ModelOffset = payloadStates.ViewportOffset,
                        Gradient = payloadStates.Gradient,
                        LayoutOrder = 20
                    })
                }
            end
        end)
    }))
end
