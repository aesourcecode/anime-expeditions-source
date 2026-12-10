--[[

UnitAttackRenderer

Builds attack text processors with a caller-owned lazy keyword tooltip resolver.

--]]

const Package = script:FindFirstAncestor("FusionPackage")
const Dependencies = require(Package.Dependencies)
const Fusion = require("@packages/Fusion")
const Keys = require(Package.Keys)
const State = require(Package.State)
const Utils = require(Package.Utils)
const innerScope = Fusion.innerScope
const SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
const KeywordsRenderer = require("./KeywordsRenderer")
const Components = {
    SplitTextLabel = SplitTextLabel,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    KeywordProcessor = require(Package.Components.Processors.Keyword)
}

return function(resolveTooltip: KeywordsRenderer.TooltipResolver)
    assert(type(resolveTooltip) == "function")
    return function(outerScope: Fusion.Scope, props: KeywordsRenderer.Properties?)
        const scope = innerScope(outerScope, Fusion, State, Components)
        const units = Dependencies.Information.Units
        const unitAttacks = scope:Computed(function(use, scope: typeof(scope))
            const units = use(units) or {}
            const output = {}

            for unitName, unitInfoState in units do
                const unitInfo = use(unitInfoState) or {}
                const upgradeInfo = unitInfo.UpgradeInfo or {}
                for _, upgradeStats in upgradeInfo do
                    const skillName = upgradeStats.SkillName
                    if skillName then
                        const displayName = upgradeStats.DisplayName or skillName or "???"
                        output[`{unitName}_{skillName}`] = {
                            DisplayName = displayName,
                            Unit = unitName
                        }
                    end
                end

                -- Skills only cast by passives/abilities have no sheet row, so pick up
                -- named SkillInfo entries SkillInfo names take priority to match
                -- GameUnitStats
                const skillInfo = unitInfo.SkillInfo or {}
                for skillName, info in skillInfo do
                    const displayName = info.DisplayName
                    if displayName then
                        output[`{unitName}_{skillName}`] = {
                            DisplayName = displayName,
                            Unit = unitName
                        }
                    end
                end
            end
            return output
        end)
        const stableKeys = scope:StableKeys(unitAttacks)
        const keywordStates = scope:KeywordProcessor("Attack")

        return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), attackKey: string)
            return `${attackKey}`,
                function(outerScope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                    const scope = innerScope(outerScope, Fusion, State, Components)
                    const attackInfo = scope:KeyOf(unitAttacks, attackKey)
                    const displayName = scope:KeyOf(attackInfo, "DisplayName")
                    const unitName = scope:KeyOf(attackInfo, "Unit")
                    const assetInfo = scope:AssetInfoProcessor(unitName)

                    return {
                        GuiObject = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                const displayName = use(displayName)
                                return Utils.weight(Utils.underline(displayName), "ExtraBold")
                            end),
                            TextGradient = keywordStates.Gradient,
                            TextSize = textProps.TextSize,
                            FontFace = textProps.FontFace,

                            [Keys.Tooltip] = function(outerScope: typeof(scope))
                                const tooltipProcessors = if props then props.TooltipProcessors else nil
                                const KeywordTooltip = resolveTooltip(tooltipProcessors)
                                const scope = innerScope(outerScope, Fusion, State, Components)

                                return KeywordTooltip(scope, {
                                    Title = displayName,
                                    Subtitle = scope:Output(string.format, "%s's Attack", assetInfo.Name),
                                    KeywordStates = keywordStates,
                                    Processors = tooltipProcessors
                                })
                            end
                        })
                    }
                end
        end)
    end
end
