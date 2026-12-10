--[[

CategoryRenderer

Shares the Category rendering body while preserving keyword constructor dispatch. Loading
this module initializes the original prefix; choosing a constructor initializes the
remaining components after that constructor's module has loaded.

--]]

const Dependencies = require("../../../Dependencies")
const Fusion = require("@packages/Fusion")
const State = require("../../../State")
const Utils = require("../../../Utils")
const innerScope = Fusion.innerScope
const KeywordProcessor = require("../../Processors/Keyword")

export type Properties = {
    AssetType: Fusion.UsedAs<string>?,
    Category: Fusion.UsedAs<string>?,
    KeywordStates: KeywordProcessor.State?,
    [any]: any
}

type KeywordRenderer = (Fusion.Scope, any) -> any

return function(keywordTooltip: KeywordRenderer)
    assert(type(keywordTooltip) == "function")
    const Components = {
        KeywordTooltip = keywordTooltip,
        KeywordProcessor = require("../../Processors/Keyword"),
        ScrollingGradient = require("../../Effects/ScrollingGradient"),
        SplitTextLabel = require("../../Base/SplitTextLabel"),
        AssetSorter = require("../../Processors/Sorters/Assets"),
        ThemedBlock = require("../../Base/StyledBlock/Themed"),
        Slot = require("../../Base/Slot"),
        ThrottledCount = require("../../Processors/ThrottledCount")
    }

    return function(outerScope: Fusion.Scope, props: Properties)
        const scope = innerScope(outerScope, Fusion, State, Components)
        const keywordStates: KeywordProcessor.State = props.KeywordStates or scope:KeywordProcessor(props.Category)

        const categoryAssets = scope:Computed(function(use)
            const assetType = use(props.AssetType) or "Unit"
            const category = use(keywordStates.Keyword)
            const output = {}

            const assets = Dependencies.Information:GetCategoryAssets(category, assetType)
            for _, assetName in assets do
                output[assetName] = { Asset = assetName }
            end

            if assetType == "Unit" then
                for assetName in output do
                    const evoName = Dependencies.Information.Evolutions:GetFirstEvolvedUnit(assetName)
                    if evoName then
                        output[assetName] = nil
                    end
                end
            end
            return output
        end)
        const sortedAssets = scope:AssetSorter({
            Assets = categoryAssets
        })
        const assetCount = scope:ThrottledCount(scope:Length(sortedAssets), 1 / 240, 1)

        return scope:KeywordTooltip(Utils.merge(props, {
            Keyword = props.Category,
            KeywordStates = keywordStates,

            Content = {
                Units = scope:ThemedBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    Wraps = true,
                    Theme = "Outlined",
                    Gradient = keywordStates.Gradient,
                    LayoutOrder = 60,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        scope:ForPairs(
                            scope:Output(table.create, assetCount, true),
                            function(use, scope: typeof(scope), index: number)
                                if index > 6 then
                                    return index
                                end

                                const assetName = scope:KeyOf(sortedAssets, index)
                                return index,
                                    scope:Slot({
                                        Size = UDim2.new(1 / 3, -8 * 2 / 3 - 1, 1, 0),
                                        Asset = assetName,
                                        AssetType = props.AssetType,
                                        LayoutOrder = index
                                    })
                            end
                        )
                    }
                })
            }
        }))
    end
end
