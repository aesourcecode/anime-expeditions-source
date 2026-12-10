--[[

Categories

Preserves standalone category fallback selection while sharing the rendering factory.

--]]

const CategoriesRenderer = require("./CategoriesRenderer")

return CategoriesRenderer(function(tooltipProcessors)
    return if tooltipProcessors
        then require("../../../Tooltips/Base/CategoryPresentation")
        else require("../../../Tooltips/Base/Category")
end)
