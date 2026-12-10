--[[

UnitAttack

Preserves standalone attack fallback selection, including omitted processor properties.

--]]

const UnitAttackRenderer = require("./UnitAttackRenderer")

return UnitAttackRenderer(function(tooltipProcessors)
    return if tooltipProcessors
        then require("../../../Tooltips/Base/KeywordPresentation")
        else require("../../../Tooltips/Base/Keyword")
end)
