--[[

AbilityPresentation

Renders ability state with the caller's description processor collection without loading
public tooltips or the shared processor collection.

--]]

const Fusion = require("@packages/Fusion")
const State = require("../../../State")
const innerScope = Fusion.innerScope
const AbilityProcessor = require("../../Processors/Ability")
const SplitTextLabel = require("../../Base/SplitTextLabel")
const Components = {
    BaseTooltip = require("../Base"),
    ScrollingGradient = require("../../Effects/ScrollingGradient"),
    SplitTextLabel = SplitTextLabel
}

export type Properties = {
    AbilityStates: AbilityProcessor.State,
    Processors: SplitTextLabel.ProcessorCollection,
    [any]: any
}

return function(outerScope: Fusion.Scope, props: Properties)
    assert(type(props.Processors) == "table", "Ability tooltips require a processor collection.")
    const scope = innerScope(outerScope, Fusion, State, Components)
    const abilityStates = props.AbilityStates

    return scope:BaseTooltip({
        Title = abilityStates.Name,
        Subtitle = abilityStates.Type,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = abilityStates.Gradient
        }),
        Gradient = abilityStates.Gradient,

        Content = {
            scope:SplitTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = abilityStates.Description,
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
