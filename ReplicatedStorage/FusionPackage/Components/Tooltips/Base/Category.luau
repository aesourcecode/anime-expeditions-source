--[[

Category

Preserves eager public Keyword initialization and its default shared description
processors. Inherited keyword constructors receive the original merged Category props.

--]]

const CategoryRenderer = require("./CategoryRenderer")
const KeywordTooltip = require("./Keyword")
const render = CategoryRenderer(KeywordTooltip)
const Fusion = require("@packages/Fusion")
const KeywordProperties = require("./KeywordProperties")

type Properties = KeywordProperties.Properties & {
    Category: Fusion.UsedAs<string>?,
    AssetType: Fusion.UsedAs<string>?
}

return function(scope: Fusion.Scope, props: Properties)
    return render(scope, props)
end
