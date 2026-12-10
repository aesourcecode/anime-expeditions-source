--[[

PassivePresentation

Renders passive state with the caller's description processor collection without loading
public tooltips or the shared processor collection.

--]]

const Fusion = require("@packages/Fusion")
const State = require("../../../State")
const innerScope = Fusion.innerScope
const PassiveProcessor = require("../../Processors/Passive")
const SplitTextLabel = require("../../Base/SplitTextLabel")
const Components = {
    BaseTooltip = require("../Base"),
    ScrollingGradient = require("../../Effects/ScrollingGradient"),
    SplitTextLabel = SplitTextLabel
}

export type Properties = {
    PassiveStates: PassiveProcessor.State,
    Processors: SplitTextLabel.ProcessorCollection,
    [any]: any
}

return function(outerScope: Fusion.Scope, props: Properties)
    assert(type(props.Processors) == "table", "Passive tooltips require a processor collection.")
    const scope = innerScope(outerScope, Fusion, State, Components)
    const passiveStates = props.PassiveStates

    return scope:BaseTooltip({
        Title = passiveStates.Name,
        Subtitle = passiveStates.Type,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = passiveStates.Gradient
        }),
        Gradient = passiveStates.Gradient,

        Content = {
            scope:SplitTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = passiveStates.Description,
                TextSize = 18,
                TextTransparency = 0.35,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextWrapped = true,

                Processors = props.Processors
            })
        }
    })
end
