--[[

Ascension

Renders an ascension icon label and loads its tooltip only when requested. The ascension
tooltip imports the presentation module directly to avoid a dependency cycle.

--]]

const AscensionPresentation = require("./AscensionPresentation")
const Fusion = require("@packages/Fusion")

export type Properties = AscensionPresentation.Properties

const function loadTooltip(): AscensionPresentation.TooltipFactory
    const AscensionTooltip = require("../../Tooltips/Base/Ascension")
    return function(scope: Fusion.Scope, ascension: Fusion.UsedAs<number>): Fusion.Child
        return AscensionTooltip(scope, {
            Ascension = ascension
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return AscensionPresentation(scope, props, loadTooltip)
end
