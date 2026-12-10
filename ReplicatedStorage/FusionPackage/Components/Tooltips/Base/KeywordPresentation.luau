--[[

KeywordPresentation

Renders a keyword tooltip using the caller's processor collection without importing the
public tooltip or its shared processor collection.

--]]

const Fusion = require("@packages/Fusion")
const State = require("../../../State")
const Utils = require("../../../Utils")
const innerScope = Fusion.innerScope
const BaseTooltip = require("../Base")
const KeywordProcessor = require("../../Processors/Keyword")
const SplitTextLabel = require("../../Base/SplitTextLabel")
const Components = {
    BaseTooltip = BaseTooltip,
    KeywordProcessor = KeywordProcessor,
    ScrollingGradient = require("../../Effects/ScrollingGradient"),
    SplitTextLabel = SplitTextLabel
}

export type Properties = {
    KeywordStates: KeywordProcessor.State?,
    Keyword: Fusion.UsedAs<string>?,
    Title: Fusion.UsedAs<string>?,
    Subtitle: Fusion.UsedAs<string>?,
    Processors: SplitTextLabel.ProcessorCollection,
    [any]: any
}

return function(outerScope: Fusion.Scope, props: Properties)
    assert(type(props.Processors) == "table", "Keyword tooltips require a processor collection.")
    const scope = innerScope(outerScope, Fusion, State, Components)
    const keywordStates = props.KeywordStates or scope:KeywordProcessor(props.Keyword)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = scope:Fallback(props.Title, keywordStates.DisplayName),
        Subtitle = scope:Fallback(props.Subtitle, keywordStates.Type),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = keywordStates.Gradient
        }),
        Gradient = keywordStates.Gradient,

        Content = {
            props.Content,

            scope:SplitTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = keywordStates.Description,
                TextSize = 18,
                TextTransparency = 0.35,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextWrapped = true,

                Processors = props.Processors
            })
        }
    }))
end
