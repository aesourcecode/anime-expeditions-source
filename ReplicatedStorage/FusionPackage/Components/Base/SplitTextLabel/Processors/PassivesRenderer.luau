--[[

PassivesRenderer

Builds passive text processors with a caller-owned lazy tooltip constructor resolver.

--]]

const Package = script:FindFirstAncestor("FusionPackage")
const Dependencies = require(Package.Dependencies)
const Fusion = require("@packages/Fusion")
const Keys = require(Package.Keys)
const State = require(Package.State)
const Utils = require(Package.Utils)
const innerScope = Fusion.innerScope
const SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
const PassiveProcessor = require(Package.Components.Processors.Passive)
const Components = {
    SplitTextLabel = SplitTextLabel,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PassiveProcessor = PassiveProcessor
}

export type Properties = {
    PreviewRange: boolean?,
    TooltipProcessors: SplitTextLabel.ProcessorCollection?
}
export type TooltipProperties = {
    PassiveStates: PassiveProcessor.State,
    Processors: SplitTextLabel.ProcessorCollection?
}
export type TooltipResolver = (SplitTextLabel.ProcessorCollection?) -> (Fusion.Scope, TooltipProperties) -> Fusion.Child

return function(resolveTooltip: TooltipResolver)
    assert(type(resolveTooltip) == "function")
    return function(outerScope: Fusion.Scope, props: Properties)
        const scope = innerScope(outerScope, Fusion, State, Components)
        const passives = scope:Fallback(scope:KeyOf(Dependencies.Passives, "Passives"), {})

        return scope:ForPairs(passives, function(use, scope: typeof(scope), passive: string)
            return `${passive}`,
                function(outerScope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                    const scope = innerScope(outerScope, Fusion, State, Components)
                    const passiveStates = scope:PassiveProcessor({
                        Passive = passive,
                        PreviewRange = props.PreviewRange
                    })

                    return {
                        GuiObject = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                const name = use(passiveStates.Name)
                                return Utils.weight(Utils.underline(name), "ExtraBold")
                            end),
                            TextGradient = passiveStates.Gradient,
                            TextSize = textProps.TextSize,
                            FontFace = textProps.FontFace,

                            [Keys.Tooltip] = function(outerScope: typeof(scope))
                                const tooltipProcessors = props.TooltipProcessors
                                const PassiveTooltip = resolveTooltip(tooltipProcessors)
                                const scope = innerScope(outerScope, Fusion, State, Components)

                                return PassiveTooltip(scope, {
                                    PassiveStates = passiveStates,
                                    Processors = tooltipProcessors
                                })
                            end
                        })
                    }
                end
        end)
    end
end
