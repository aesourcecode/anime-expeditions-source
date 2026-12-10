local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    EventProcessor = require(Package.Components.Processors.Event)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    EventId: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local eventStates = scope:EventProcessor(props)

    return {
        DisplayName = eventStates.DisplayName,
        Label = "Limited Event Gamemode",

        Header = eventStates.Label,

        Title = eventStates.TimerText,

        Subtitle = "Available to Enter!",

        PreviewImage = eventStates.BackgroundImage,

        Labels = {
            [1] = eventStates.TimerText
        }
    }
end
