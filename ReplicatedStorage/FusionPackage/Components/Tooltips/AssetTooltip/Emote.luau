local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local EmoteProcessor = require(Package.Components.Processors.Asset.Emote)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ModelPreview = require(Package.Components.Tooltips.Styling.ModelPreview),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    PlayerModel = require(Package.Components.Processors.PlayerModel)
}

type Properties = BaseTooltip.Properties & {
    EmoteStates: EmoteProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local emoteStates: EmoteProcessor.State = props.EmoteStates or scope:EmoteProcessor(props)
    local hasType = scope:IsValid(emoteStates.SubType)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = emoteStates.Name,
        Subtitle = scope:Switch(hasType)({
            [true] = scope:Output(string.format, "%s %s Emote", emoteStates.Rarity, emoteStates.SubType),
            [false] = scope:Output(string.format, "%s Emote", emoteStates.Rarity)
        }),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = emoteStates.Gradient
        }),
        Description = emoteStates.Description,
        Gradient = emoteStates.Gradient,

        Content = {
            props.Content,

            scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HidePreview) then
                    return {
                        scope:ModelPreview({
                            Model = scope:PlayerModel(),
                            Animation = emoteStates.Animation,
                            ModelOffset = emoteStates.ViewportOffset,
                            Gradient = emoteStates.Gradient,
                            LayoutOrder = 20
                        })
                    }
                end
            end)
        }
    }))
end
