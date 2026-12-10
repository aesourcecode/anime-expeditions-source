--[[

QuestProcessorAssembly

Assembles the canonical Quest collection with caller-supplied processor constructors.
Forwards the original property table to every child without adding defaults.

--]]

const Package = script:FindFirstAncestor("FusionPackage")
const Fusion = require("@packages/Fusion")
const State = require(Package.State)
const SplitTextLabel = require("../../SplitTextLabel")
const innerScope = Fusion.innerScope

export type Properties = {
    TooltipProcessors: SplitTextLabel.ProcessorCollection?
}
type Factory = (Fusion.Scope, Properties) -> Fusion.UsedAs<SplitTextLabel.Processors>
export type Constructors = {
    AreasTextProcessor: Factory,
    BannersTextProcessor: Factory,
    CategoriesTextProcessor: Factory,
    EventsTextProcessor: Factory,
    ExpeditionBuildingsTextProcessor: Factory,
    GamemodesTextProcessor: Factory,
    ItemsTextProcessor: Factory,
    KeywordsTextProcessor: Factory,
    MapsTextProcessor: Factory,
    QuestsTextProcessor: Factory,
    UnitsTextProcessor: Factory
}

return function(constructors: Constructors)
    assert(type(constructors) == "table")
    return function(outerScope: Fusion.Scope, props: Properties): SplitTextLabel.ProcessorCollection
        const scope = innerScope(outerScope, Fusion, State, constructors)
        return {
            scope:MapsTextProcessor(props),
            scope:ItemsTextProcessor(props),
            scope:UnitsTextProcessor(props),
            scope:AreasTextProcessor(props),
            scope:QuestsTextProcessor(props),
            scope:EventsTextProcessor(props),
            scope:BannersTextProcessor(props),
            scope:KeywordsTextProcessor(props),
            scope:GamemodesTextProcessor(props),
            scope:CategoriesTextProcessor(props),
            scope:ExpeditionBuildingsTextProcessor(props)
        }
    end
end
