--[[

Element

Renders an element icon and loads its default tooltip only when requested. Tooltip
previews import the presentation module directly to avoid a dependency cycle.

--]]

const ElementPresentation = require("./ElementPresentation")
const Fusion = require("@packages/Fusion")

export type Properties = ElementPresentation.Properties

const function loadTooltip(): ElementPresentation.TooltipFactory
    const ElementTooltip = require("../Tooltips/Base/Element")
    return function(scope: Fusion.Scope, props: Properties): Fusion.Child
        return ElementTooltip(scope, {
            Size = UDim2.fromOffset(360, 0),
            Element = props.Element
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return ElementPresentation(scope, props, loadTooltip)
end
