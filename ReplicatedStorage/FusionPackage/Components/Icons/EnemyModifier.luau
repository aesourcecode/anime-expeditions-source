--[[

EnemyModifier

Renders an enemy modifier icon and lazily loads its default info tooltip. Info previews
import the tooltip-independent presentation to avoid a static dependency cycle.

--]]

const Colors = require("../../Colors")
const EnemyModifierPresentation = require("./EnemyModifierPresentation")
const EnemyModifierProcessor = require("../Processors/EnemyModifier")
const Fusion = require("@packages/Fusion")
const Children = Fusion.Children

export type Properties = EnemyModifierPresentation.Properties

const function loadTooltip(): EnemyModifierPresentation.TooltipFactory
    const EnemyModifierInfo = require("../Menu/MapSelection/EnemyModifierInfo")
    return function(scope: Fusion.Scope, modifierStates: EnemyModifierProcessor.State): Fusion.Child
        return EnemyModifierInfo(scope, {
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
    return EnemyModifierPresentation(scope, props, loadTooltip)
end
