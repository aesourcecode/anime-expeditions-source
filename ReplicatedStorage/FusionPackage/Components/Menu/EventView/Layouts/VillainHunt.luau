local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseBossHuntLayout = require(Package.Components.Menu.EventView.Layouts.BaseBossHunt)
local Components = {
    BaseBossHuntLayout = require(Package.Components.Menu.EventView.Layouts.BaseBossHunt),
    EventBackground = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.Background)
}

type Properties = BaseBossHuntLayout.Properties

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local gradient = eventStates.Gradient
    local intro = scope:Intro(6)

    return scope:BaseBossHuntLayout(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:EventBackground({
                EventStates = eventStates,
                Gradient = gradient,
                Intro = intro
            })
        }
    }))
end
