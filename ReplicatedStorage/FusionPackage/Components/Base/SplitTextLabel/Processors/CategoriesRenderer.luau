--[[

CategoriesRenderer

Builds category text processors with a caller-owned lazy tooltip constructor resolver.

--]]

const Package = script:FindFirstAncestor("FusionPackage")
const Dependencies = require(Package.Dependencies)
const Fusion = require("@packages/Fusion")
const Keys = require(Package.Keys)
const State = require(Package.State)
const Utils = require(Package.Utils)
const innerScope = Fusion.innerScope
const SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
const KeywordProcessor = require(Package.Components.Processors.Keyword)
const Components = {
    SplitTextLabel = SplitTextLabel,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    KeywordProcessor = KeywordProcessor
}

export type Properties = {
    TooltipProcessors: SplitTextLabel.ProcessorCollection?
}
export type TooltipProperties = {
    AssetType: string?,
    KeywordStates: KeywordProcessor.State,
    Processors: SplitTextLabel.ProcessorCollection?
}
export type TooltipResolver = (SplitTextLabel.ProcessorCollection?) -> (Fusion.Scope, TooltipProperties) -> Fusion.Child

return function(resolveTooltip: TooltipResolver)
    assert(type(resolveTooltip) == "function")
    return function(outerScope: Fusion.Scope, props: Properties)
        const scope = innerScope(outerScope, Fusion, State, Components)
        const keywords = scope:TKeyOf(Dependencies.Keywords, { "Keywords" }, {})
        const categories = scope:Computed(function(use)
            const keywords = use(keywords)
            const output = {}

            for keyword, keywordInfo in keywords do
                if keywordInfo.Type ~= "Category" then
                    continue
                end
                for _, assetType in { "Unit", "Equipment" } do
                    output[keyword .. assetType] = { Keyword = keyword, AssetType = assetType }
                end
                output[keyword] = { Keyword = keyword }
            end
            return output
        end)

        return scope:ForPairs(categories, function(use, scope: typeof(scope), keyword: string, info)
            return `$Category_{keyword}`,
                function(outerScope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                    const scope = innerScope(outerScope, Fusion, State, Components)
                    const keywordStates = scope:KeywordProcessor(info.Keyword)
                    const assetType = info.AssetType

                    return {
                        GuiObject = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                const name = use(keywordStates.DisplayName)
                                return Utils.weight(Utils.underline(name), "ExtraBold")
                            end),
                            TextGradient = keywordStates.Gradient,
                            TextSize = textProps.TextSize,
                            FontFace = textProps.FontFace,

                            [Keys.Tooltip] = function(outerScope: typeof(scope))
                                const tooltipProcessors = props.TooltipProcessors
                                const CategoryTooltip = resolveTooltip(tooltipProcessors)
                                const scope = innerScope(outerScope, Fusion, State, Components)

                                return CategoryTooltip(scope, {
                                    KeywordStates = keywordStates,
                                    AssetType = assetType,
                                    Processors = tooltipProcessors
                                })
                            end
                        })
                    }
                end
        end)
    end
end
