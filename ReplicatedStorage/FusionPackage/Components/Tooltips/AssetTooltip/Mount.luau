local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local MountProcessor = require(Package.Components.Processors.Asset.Mount)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ModelPreview = require(Package.Components.Tooltips.Styling.ModelPreview),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    MountProcessor = require(Package.Components.Processors.Asset.Mount)
}

type Properties = BaseTooltip.Properties & {
    MountStates: MountProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local mountStates: MountProcessor.State = props.MountStates or scope:MountProcessor(props)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = mountStates.Name,
        Subtitle = scope:Output(string.format, "%s Mount", mountStates.Rarity),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = mountStates.Gradient
        }),
        Description = mountStates.Description,
        Gradient = mountStates.Gradient,

        Content = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.HidePreview) then
                local osClock = scope:OsClock(1 / 25)

                return {
                    scope:ModelPreview({
                        Model = mountStates.Model,
                        Animation = mountStates.Animation,
                        CameraDistance = 1,
                        CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                            local osClock = use(osClock)
                            return -0.75 + osClock * 0.25
                        end),
                        RotationOffset = 0,
                        CameraOffset = mountStates.CameraOffset,
                        ModelOffset = mountStates.ViewportOffset,
                        Gradient = mountStates.Gradient,
                        LayoutOrder = 20
                    })
                }
            end
        end)
    }))
end
