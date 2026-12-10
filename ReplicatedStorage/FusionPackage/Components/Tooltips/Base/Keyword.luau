--[[

Keyword

Renders a keyword tooltip whose description uses the shared Unit text processors.
Processors with an injected collection use the presentation directly.

--]]

const Fusion = require("@packages/Fusion")
-- Initialize actions and sounds before shared processor synchronization can yield.
require("../../../State")
const TextProcessors = require("../../../TextProcessors")
const Utils = require("../../../Utils")
const KeywordPresentation = require("./KeywordPresentation")
const KeywordProperties = require("./KeywordProperties")

export type Properties = KeywordProperties.Properties

return function(scope: Fusion.Scope, props: Properties)
    return KeywordPresentation(
        scope,
        Utils.merge(props, {
            Processors = TextProcessors.Unit
        })
    )
end
