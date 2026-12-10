local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BossRushPortalOrb = require(Package.Components.Gamemodes.BossRush.BossRushPortalOrb)
local ThemedButton = require(Package.Components.Base.Button.Themed)
local Components = {
    ThemedButton = require(Package.Components.Base.Button.Themed),
    BossRushPortalOrb = require(Package.Components.Gamemodes.BossRush.BossRushPortalOrb)
}

type Properties = ThemedButton.Properties & BossRushPortalOrb.Properties & {}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:ThemedButton(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:BossRushPortalOrb({
                Size = UDim2.fromScale(1, 1),
                Index = props.Index,
                Gradient = props.Gradient,
                IsFilled = props.Selected
            })
        }
    }))
end
