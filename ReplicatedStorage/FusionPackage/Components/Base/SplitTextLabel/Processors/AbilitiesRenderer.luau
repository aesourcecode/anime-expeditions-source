--[[

AbilitiesRenderer

Builds ability text processors with a caller-owned lazy tooltip constructor resolver.

--]]

const Package = script:FindFirstAncestor("FusionPackage")
const Dependencies = require(Package.Dependencies)
const Fusion = require("@packages/Fusion")
const Keys = require(Package.Keys)
const State = require(Package.State)
const Utils = require(Package.Utils)
const innerScope = Fusion.innerScope
const SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
const AbilityProcessor = require(Package.Components.Processors.Ability)
const Components = {
    SplitTextLabel = SplitTextLabel,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AbilityProcessor = AbilityProcessor
}

export type Properties = {
    PreviewRange: boolean?,
    TooltipProcessors: SplitTextLabel.ProcessorCollection?
}
export type TooltipProperties = {
    AbilityStates: AbilityProcessor.State,
    Processors: SplitTextLabel.ProcessorCollection?
}
export type TooltipResolver = (SplitTextLabel.ProcessorCollection?) -> (Fusion.Scope, TooltipProperties) -> Fusion.Child

return function(resolveTooltip: TooltipResolver)
    assert(type(resolveTooltip) == "function")
    return function(outerScope: Fusion.Scope, props: Properties)
        const scope = innerScope(outerScope, Fusion, State, Components)
        const abilities = scope:Fallback(scope:KeyOf(Dependencies.Abilities, "Abilities"), {})

        return scope:ForPairs(abilities, function(use, scope: typeof(scope), ability: string)
            return `${ability}`,
                function(outerScope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                    const scope = innerScope(outerScope, Fusion, State, Components)
                    const abilityStates = scope:AbilityProcessor({
                        Ability = ability,
                        PreviewRange = props.PreviewRange
                    })

                    return {
                        GuiObject = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                const name = use(abilityStates.Name)
                                return Utils.weight(Utils.underline(name), "ExtraBold")
                            end),
                            TextGradient = abilityStates.Gradient,
                            TextSize = textProps.TextSize,
                            FontFace = textProps.FontFace,

                            [Keys.Tooltip] = function(outerScope: typeof(scope))
                                const tooltipProcessors = props.TooltipProcessors
                                const AbilityTooltip = resolveTooltip(tooltipProcessors)
                                const scope = innerScope(outerScope, Fusion, State, Components)

                                return AbilityTooltip(scope, {
                                    AbilityStates = abilityStates,
                                    Processors = tooltipProcessors
                                })
                            end
                        })
                    }
                end
        end)
    end
end
