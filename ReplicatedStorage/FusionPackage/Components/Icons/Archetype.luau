--[[

Archetype

Renders an archetype icon and loads its default tooltip only when requested. Tooltip
previews import the presentation module directly to avoid a dependency cycle.

--]]

const ArchetypePresentation = require("./ArchetypePresentation")
const Fusion = require("@packages/Fusion")

export type Properties = ArchetypePresentation.Properties

const function loadTooltip(): ArchetypePresentation.TooltipFactory
    const ArchetypeTooltip = require("../Tooltips/Base/Archetype")
    return function(scope: Fusion.Scope, props: Properties): Fusion.Child
        return ArchetypeTooltip(scope, {
            Size = UDim2.fromOffset(360, 0),
            Archetype = props.Archetype
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return ArchetypePresentation(scope, props, loadTooltip)
end
