--[[

Abilities

Preserves standalone ability fallback selection while sharing the rendering factory.

--]]

const AbilitiesRenderer = require("./AbilitiesRenderer")

return AbilitiesRenderer(function(tooltipProcessors)
    return if tooltipProcessors
        then require("../../../Tooltips/Base/AbilityPresentation")
        else require("../../../Tooltips/Base/Ability")
end)
