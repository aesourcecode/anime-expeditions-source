--[[

FilterSelectionTypes

Shares the filter prompt's existing properties and constructor contract outside its
filter-layout discovery children.

--]]

const Fusion = require("@packages/Fusion")

export type Properties = {
    Filters: any,
    ForcedFilters: Fusion.UsedAs<{}>?,
    FilterType: Fusion.UsedAs<string>,
    DisableSorters: Fusion.UsedAs<boolean>?,

    Gradient: Fusion.UsedAs<ColorSequence>?,
    StackOrder: number?,
    [any]: any
}
export type Constructor = (Fusion.Scope, Properties) -> Fusion.Scope

return {}
