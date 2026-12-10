--[[

UnitSelection

Composes the unit-picker presentation with the public filter prompt constructor.

--]]

const UnitSelectionPresentation = require("./UnitSelectionPresentation")

const FilterSelection = require("./FilterSelection")
const Fusion = require("@packages/Fusion")

export type Properties = UnitSelectionPresentation.Properties

return function(scope: Fusion.Scope, props: Properties)
    return UnitSelectionPresentation(scope, props, FilterSelection)
end
