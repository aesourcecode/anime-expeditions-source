local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local ElementProcessor = require(Package.Components.Processors.Element)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ElementIcon = require("../../Icons/ElementPresentation"),
    ElementProcessor = ElementProcessor,
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = ElementProcessor.Properties & {
    ElementStates: ElementProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local elementStates: ElementProcessor.State = props.ElementStates or scope:ElementProcessor(props)
    local _hasAdvantage = scope:IsValid(elementStates.Unit.Advantage)
    local _hasDisadvantage = scope:IsValid(elementStates.Unit.Disadvantage)

    return scope:BaseTooltip({
        Title = elementStates.Name,
        Subtitle = "Unit Element",
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = elementStates.Gradient
        }),
        Description = elementStates.Unit.Description,
        Gradient = elementStates.Gradient,

        PreviewContent = {
            scope:ElementIcon({
                Size = UDim2.fromOffset(64, 64),
                ElementStates = elementStates,
                Animated = true
            })
        }
    })
end
