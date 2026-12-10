--[[

Ability

Renders ability state with the shared Unit description processors. Text processors with an
injected collection use the presentation directly.

--]]

const Fusion = require("@packages/Fusion")
-- Initialize actions and sounds before shared processor synchronization can yield.
require("../../../State")
const TextProcessors = require("../../../TextProcessors")
const AbilityProcessor = require("../../Processors/Ability")
const AbilityPresentation = require("./AbilityPresentation")

type Properties = {
    AbilityStates: AbilityProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    return AbilityPresentation(scope, {
        AbilityStates = props.AbilityStates,
        Processors = TextProcessors.Unit
    })
end
