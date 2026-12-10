--[[

Filters

Composes the filter-button presentation with the public filter prompt constructor.

--]]

const FiltersPresentation = require("./FiltersPresentation")

const FilterSelection = require("@game/ReplicatedStorage/FusionPackage/Components/Prompts/FilterSelection")
const Fusion = require("@packages/Fusion")

type Properties = FiltersPresentation.Properties

return function(scope: Fusion.Scope, props: Properties)
    return FiltersPresentation(scope, props, FilterSelection)
end
