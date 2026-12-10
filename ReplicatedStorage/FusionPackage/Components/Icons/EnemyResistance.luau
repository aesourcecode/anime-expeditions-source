--[[

EnemyResistance

Renders an enemy resistance icon and lazily loads its default info tooltip. Info previews
import the tooltip-independent presentation to avoid a static dependency cycle.

--]]

const Colors = require("../../Colors")
const EnemyResistancePresentation = require("./EnemyResistancePresentation")
const Fusion = require("@packages/Fusion")
const Children = Fusion.Children

export type Properties = EnemyResistancePresentation.Properties

const function loadTooltip(): EnemyResistancePresentation.TooltipFactory
    const EnemyResistanceInfo = require("../Menu/MapSelection/EnemyResistanceInfo")
    return function(
        scope: Fusion.Scope,
        typeStates: EnemyResistancePresentation.TypeStates,
        props: Properties
    ): Fusion.Child
        return EnemyResistanceInfo(scope, {
            Size = UDim2.fromOffset(320, 0),
            TypeStates = typeStates,
            ResistanceAmount = props.ResistanceAmount,
            BackgroundTransparency = 0.05,
            BackgroundColor3 = Colors.Black,
            [Children] = scope:New "UIScale" {
                Scale = scope:DeviceScale()
            }
        })
    end
end

return function(scope: Fusion.Scope, props: Properties)
    return EnemyResistancePresentation(scope, props, loadTooltip)
end
