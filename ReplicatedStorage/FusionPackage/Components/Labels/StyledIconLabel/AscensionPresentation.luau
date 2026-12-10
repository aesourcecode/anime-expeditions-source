--[[

AscensionPresentation

Renders an ascension icon label without importing its tooltip. The public label supplies
the tooltip factory, while the ascension tooltip uses this presentation directly so that
the tooltip never imports the label that imports it.

--]]

const Colors = require("../../../Colors")
require("../../../Dependencies")
const Fusion = require("@packages/Fusion")
const Images = require("../../../Images")
const Keys = require("../../../Keys")
const State = require("../../../State")
const Utils = require("../../../Utils")
const Children = Fusion.Children
const innerScope = Fusion.innerScope
const StyledIconLabel = require("../StyledIconLabel")
const Components = {
    Block = require("../../Base/Block"),
    Icon_26px = require("../../Icons/Icon_26px"),
    StyledIconLabel = StyledIconLabel
}

export type Properties = StyledIconLabel.Properties & {
    Ascension: Fusion.UsedAs<number>?,
    ImageTransparency: Fusion.UsedAs<number>?
}
export type TooltipFactory = (Fusion.Scope, Fusion.UsedAs<number>) -> Fusion.Child
const DefaultProperties: Properties = {
    Ascension = 0,
    Gradient = Colors.Gradients.Legendary
}

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: () -> TooltipFactory)
    assert(type(loadTooltip) == "function", "Ascension labels require a tooltip loader.")
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    const ascension = scope:Fallback(props.Ascension, 0)

    return scope:StyledIconLabel(Utils.merge(props, {
        Icon = Images.Icons_26px.Ascension,
        PaddingRight = UDim.new(0, 8),

        Content = scope:Block({
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, -8),
            LayoutOrder = 100,

            [Children] = scope:ForPairs(table.create(3, true), function(use, scope: typeof(scope), index: number)
                const isEmpty = scope:IsLessThan(ascension, index)

                return index,
                    scope:Icon_26px({
                        Icon = Images.Icons_26px.AscensionStar,
                        ImageGradient = scope:Switch(isEmpty)({
                            [true] = Colors.Gradients.DarkGrey,
                            [false] = props.Gradient
                        }),
                        ImageTransparency = props.ImageTransparency
                    })
            end)
        }),

        [Keys.Tooltip] = function(outerTooltipScope: Fusion.Scope)
            const createTooltip = loadTooltip()
            const tooltipScope = innerScope(outerTooltipScope, Fusion, State, Components)
            return createTooltip(tooltipScope, ascension)
        end
    }))
end
