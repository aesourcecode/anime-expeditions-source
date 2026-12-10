--[[

Passive

Renders passive state with the shared Unit description processors. Text processors with an
injected collection use the presentation directly.

--]]

const Fusion = require("@packages/Fusion")
-- Initialize actions and sounds before shared processor synchronization can yield.
require("../../../State")
const TextProcessors = require("../../../TextProcessors")
const PassiveProcessor = require("../../Processors/Passive")
const PassivePresentation = require("./PassivePresentation")

type Properties = {
    PassiveStates: PassiveProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    return PassivePresentation(scope, {
        PassiveStates = props.PassiveStates,
        Processors = TextProcessors.Unit
    })
end
