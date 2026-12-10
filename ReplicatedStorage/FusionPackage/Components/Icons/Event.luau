--[[

Event

Renders an event icon with its default tooltip constructed eagerly when enabled. Tooltip
previews import the independent presentation to avoid a dependency cycle.

--]]

const EventPresentation = require("./EventPresentation")
const Fusion = require("@packages/Fusion")

export type Properties = EventPresentation.Properties

const function loadTooltip(): EventPresentation.TooltipFactory
    const EventTooltip = require("../Tooltips/Event")
    return function(scope: Fusion.Scope, eventStates): Fusion.Child
        return EventTooltip(scope, {
            EventStates = eventStates
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return EventPresentation(scope, props, loadTooltip)
end
