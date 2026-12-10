-- Empty, like Content.VillainInvasion: Layouts.HalloweenEvent draws the whole page.
local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")

local EventProcessor = require(Package.Components.Processors.Event)

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    return {}
end
