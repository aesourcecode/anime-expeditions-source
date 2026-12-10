local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Flipbook = require(Package.Components.Effects.Flipbook)
local Parameters = {
    RingScale = 1.20
}

local Components = {
    Flipbook = require(Package.Components.Effects.Flipbook),
    Ring = require(Package.Components.Effects.Flipbook.Ring),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    Glow = require(Package.Components.Effects.Flipbook.Glow)
}

return function(scope: Fusion.Scope, props: Flipbook.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return {
        scope:Ring(table.clone(props)),
        scope:Sparkle(table.clone(props)),
        scope:Glow(table.clone(props))
    }
end
