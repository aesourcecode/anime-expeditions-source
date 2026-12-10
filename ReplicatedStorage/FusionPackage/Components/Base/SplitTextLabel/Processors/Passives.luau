--[[

Passives

Preserves standalone passive fallback selection while sharing the rendering factory.

--]]

const PassivesRenderer = require("./PassivesRenderer")

return PassivesRenderer(function(tooltipProcessors)
    return if tooltipProcessors
        then require("../../../Tooltips/Base/PassivePresentation")
        else require("../../../Tooltips/Base/Passive")
end)
