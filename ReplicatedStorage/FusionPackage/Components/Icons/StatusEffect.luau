--[[

StatusEffect

Renders a status effect icon and loads its default tooltip with shared Unit processors
only when requested. Tooltip previews import the presentation directly.

--]]

const Fusion = require("@packages/Fusion")
const StatusEffectPresentation = require("./StatusEffectPresentation")

export type Properties = StatusEffectPresentation.Properties

const function loadTooltip(): StatusEffectPresentation.TooltipFactory
    const StatusEffectTooltip = require("../Tooltips/Base/StatusEffect")
    const TextProcessors = require("../../TextProcessors")
    return function(scope, props, effectStates)
        return StatusEffectTooltip(scope, {
            Size = UDim2.fromOffset(360, 0),
            StatusEffectStates = effectStates,
            Stacks = props.Stacks,
            Processors = TextProcessors.Unit
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return StatusEffectPresentation(scope, props, loadTooltip)
end
