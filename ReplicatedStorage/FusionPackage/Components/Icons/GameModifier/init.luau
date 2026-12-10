--[[

GameModifier

Renders a game modifier icon and loads its default tooltip only when requested. Tooltip
previews import the child presentation directly to avoid a dependency cycle.

--]]

const Colors = require("../../Colors")
-- Initializes package dependencies before any processor or component module loads
require("../../Dependencies")
const Fusion = require("@packages/Fusion")
const Presentation = require("@self/Presentation")
const Children = Fusion.Children

export type Properties = Presentation.Properties

const function loadTooltip(): Presentation.TooltipFactory
    const GameModifierInfo = require("../Menu/MapSelection/GameModifierInfo")
    return function(scope: Fusion.Scope, modifierStates): Fusion.Child
        return GameModifierInfo(scope, {
            Size = UDim2.fromOffset(320, 0),
            ModifierStates = modifierStates,
            BackgroundTransparency = 0.05,
            BackgroundColor3 = Colors.Black,

            [Children] = scope:New "UIScale" {
                Scale = scope:DeviceScale()
            }
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return Presentation(scope, props, loadTooltip)
end
