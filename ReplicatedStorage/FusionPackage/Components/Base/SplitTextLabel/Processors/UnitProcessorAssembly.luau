--[[

UnitProcessorAssembly

Assembles the canonical Unit collection with caller-supplied processor constructors.
Allocates the collection before factories run and forwards a cloned property table.

--]]

const Package = script:FindFirstAncestor("FusionPackage")
const Fusion = require("@packages/Fusion")
const State = require(Package.State)
const SplitTextLabel = require("../../SplitTextLabel")
const innerScope = Fusion.innerScope

export type Properties = {
    PreviewRange: boolean?,
    TooltipProcessors: SplitTextLabel.ProcessorCollection?
}
export type Factory = (Fusion.Scope, Properties) -> Fusion.UsedAs<SplitTextLabel.Processors>
export type Constructors = {
    AbilitiesTextProcessor: Factory,
    ElementsTextProcessor: Factory,
    ItemsTextProcessor: Factory,
    KeywordsTextProcessor: Factory,
    PassivesTextProcessor: Factory,
    StatusEffectsTextProcessor: Factory,
    TraitsTextProcessor: Factory,
    UnitAttackTextProcessor: Factory,
    UnitsTextProcessor: Factory
}

return function(constructors: Constructors)
    assert(type(constructors) == "table")
    return function(outerScope: Fusion.Scope, props: Properties): SplitTextLabel.ProcessorCollection
        const scope = innerScope(outerScope, Fusion, State, constructors)
        const processors: SplitTextLabel.ProcessorCollection = {}
        const childProps = table.clone(props)
        childProps.TooltipProcessors = props.TooltipProcessors or processors

        table.insert(processors, scope:ElementsTextProcessor(childProps))
        table.insert(processors, scope:KeywordsTextProcessor(childProps))
        table.insert(processors, scope:StatusEffectsTextProcessor(childProps))
        table.insert(processors, scope:PassivesTextProcessor(childProps))
        table.insert(processors, scope:AbilitiesTextProcessor(childProps))
        table.insert(processors, scope:UnitAttackTextProcessor(childProps))
        table.insert(processors, scope:ItemsTextProcessor(childProps))
        table.insert(processors, scope:UnitsTextProcessor(childProps))
        table.insert(processors, scope:TraitsTextProcessor(childProps))
        return processors
    end
end
