local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local TraitProcessor = require(Package.Components.Processors.Trait)
local Components = {
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TraitProcessor = require(Package.Components.Processors.Trait),
    TraitTooltip = require(Package.Components.Tooltips.Base.Trait)
}

export type Properties = StyledIconLabel.Properties & TraitProcessor.Properties

local DefaultProperties: Properties = {
    StyledBlockConstructor = Components.GradientBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local traitStates = scope:TraitProcessor(props)

    return scope:StyledIconLabel(Utils.merge(props, {
        Text = traitStates.Trait,
        Icon = scope:Switch(traitStates.Trait)(Images.Icons_26px),
        Gradient = scope:ScrollingGradient({
            ColorSequence = traitStates.Gradient,
            Keypoints = 4
        }),

        [Keys.Tooltip] = function(scope: typeof(scope))
            local scope = innerScope(scope, Fusion, State, Components)
            return scope:TraitTooltip({ TraitStates = traitStates })
        end
    }))
end
