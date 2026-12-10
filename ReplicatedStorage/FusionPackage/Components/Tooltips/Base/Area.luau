local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local AreaProcessor = require(Package.Components.Processors.Area)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AreaProcessor = require(Package.Components.Processors.Area)
}

type Properties = AreaProcessor.Properties & {
    AreaStates: AreaProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local areaStates: AreaProcessor.State = props.AreaStates or scope:AreaProcessor(props)

    return scope:BaseTooltip({
        Title = areaStates.DisplayName,
        Subtitle = scope:Output(string.format, "%s Area", areaStates.Type),
        SubtitleGradient = areaStates.Gradient,
        SubtitleGradientRotation = 90,
        Description = areaStates.Description,
        Gradient = areaStates.Gradient
    })
end
