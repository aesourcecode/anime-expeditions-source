local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

type Properties = BaseTooltip.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = assetStates.Name,
        Subtitle = assetStates.DisplayType,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = assetStates.Gradient
        }),
        Description = assetStates.Description,
        Gradient = assetStates.Gradient,

        PreviewContent = scope:Computed(function(use, scope: typeof(scope))
            if use(props.HidePreview) then
                return
            end

            return scope:AssetIcon({
                Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
                AssetStates = assetStates,
                ImageTransparency = scope:Lerp(1, 0, intro),
                Shining = true,

                OnContentConstructed = function(scope: Fusion.Scope, content: Fusion.Child)
                    local scope = innerScope(scope, Fusion, State, Components)

                    scope:Hydrate(content) {
                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.4, 0),
                                NumberSequenceKeypoint.new(1, 1)
                            }),
                            Rotation = 90
                        }
                    }
                end
            })
        end)
    }))
end
