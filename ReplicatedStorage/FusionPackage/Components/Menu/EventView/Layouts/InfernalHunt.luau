local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseBossHuntLayout = require(Package.Components.Menu.EventView.Layouts.BaseBossHunt)
local Components = {
    BaseBossHuntLayout = require(Package.Components.Menu.EventView.Layouts.BaseBossHunt),
    UIParticles = require(Package.Components.UIParticles.UIParticles)
}

type Properties = BaseBossHuntLayout.Properties

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local gradient = eventStates.Gradient

    return scope:BaseBossHuntLayout(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:UIParticles({
                Preset = "BossRushBanner",
                Gradient = gradient
            })
        }
    }))
end
