--[[

CategoryPresentation

Renders Category content with the caller's exact processor collection without loading
public Keyword or the shared collection. Validation precedes rendering scope allocation.

--]]

const CategoryRenderer = require("./CategoryRenderer")
const KeywordPresentation = require("./KeywordPresentation")
const render = CategoryRenderer(KeywordPresentation)
const Fusion = require("@packages/Fusion")

type Properties = KeywordPresentation.Properties & {
    AssetType: Fusion.UsedAs<string>?,
    Category: Fusion.UsedAs<string>?
}

return function(scope: Fusion.Scope, props: Properties)
    assert(type(props.Processors) == "table", "Category tooltips require a processor collection.")
    return render(scope, props)
end
