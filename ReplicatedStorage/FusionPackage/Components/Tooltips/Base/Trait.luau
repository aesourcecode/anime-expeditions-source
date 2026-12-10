local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local TraitProcessor = require(Package.Components.Processors.Trait)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    TraitProcessor = require(Package.Components.Processors.Trait),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    TraitStates: TraitProcessor.State?,
    Trait: Fusion.UsedAs<string>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(360, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local traitStates: TraitProcessor.State = props.TraitStates or scope:TraitProcessor(props.Trait)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = traitStates.Name,
        Subtitle = scope:Computed(function(use, scope: typeof(scope))
            local rarity = use(traitStates.Rarity)
            return `{rarity} Trait`
        end),
        Description = traitStates.Description,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = traitStates.Gradient
        }),
        Gradient = traitStates.Gradient
    }))
end
