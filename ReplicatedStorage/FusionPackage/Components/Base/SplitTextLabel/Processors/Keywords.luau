--[[

Keywords

Preserves standalone keyword fallback selection while sharing the rendering factory.

--]]

const KeywordsRenderer = require("./KeywordsRenderer")

return KeywordsRenderer(function(tooltipProcessors)
    return if tooltipProcessors
        then require("../../../Tooltips/Base/KeywordPresentation")
        else require("../../../Tooltips/Base/Keyword")
end)
