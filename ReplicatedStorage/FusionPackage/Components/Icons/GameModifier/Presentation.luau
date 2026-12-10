--[[

Presentation

Renders game modifier icons without importing their tooltip. Dynamic variants remain
children of the public icon module, while tooltip previews use this child directly.

--]]

-- Initializes package dependencies before any processor or component module loads
require("../../../Dependencies")
const Fusion = require("@packages/Fusion")
const Keys = require("../../../Keys")
-- Retains the Sounds module's one-time reset of its child sounds.
require("../../../Sounds")
const State = require("../../../State")
const Utils = require("../../../Utils")
const Children = Fusion.Children
const innerScope = Fusion.innerScope
const Frame = require("../../Base/Frame")
const GameModifierProcessor = require("../../Processors/GameModifier")
const Components = {
    Frame = Frame,
    GameModifierProcessor = GameModifierProcessor,
    ScrollingGradient = require("../../Effects/ScrollingGradient"),
    SoftGlow = require("../../Decals/SoftGlow")
}

export type Properties = {
    AnchorPoint: index<Frame.Properties, "AnchorPoint">,
    AutomaticSize: index<Frame.Properties, "AutomaticSize">,
    BackgroundColor3: index<Frame.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<Frame.Properties, "BackgroundTransparency">,
    ClipsDescendants: index<Frame.Properties, "ClipsDescendants">,
    InputSink: index<Frame.Properties, "InputSink">,
    Interactable: index<Frame.Properties, "Interactable">,
    LayoutOrder: index<Frame.Properties, "LayoutOrder">,
    Parent: Fusion.UsedAs<Instance?>?,
    Position: index<Frame.Properties, "Position">,
    Rotation: index<Frame.Properties, "Rotation">,
    Size: index<Frame.Properties, "Size">,
    SizeConstraint: index<Frame.Properties, "SizeConstraint">,
    Visible: index<Frame.Properties, "Visible">,
    ZIndex: index<Frame.Properties, "ZIndex">,

    Animated: Fusion.UsedAs<boolean>?,
    HasTooltip: boolean?,
    ImageTransparency: Fusion.UsedAs<number>?,
    Modifier: Fusion.UsedAs<string>?,
    ModifierStates: GameModifierProcessor.State?,
    StepTime: Fusion.UsedAs<number>?,
    Value: Fusion.UsedAs<number | { [string]: number }>?,
    [any]: any
}
export type TooltipFactory = (Fusion.Scope, GameModifierProcessor.State) -> Fusion.Child
const DefaultProperties = {
    Size = UDim2.fromOffset(48, 48),
    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: (() -> TooltipFactory)?)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    -- States
    const modifierStates = props.ModifierStates or scope:GameModifierProcessor(props)
    const constructorModule = scope:ChildOf(script.Parent, modifierStates.Modifier)
    const iconContent = scope:Computed(function(use, scope: typeof(scope))
        const variantModule = use(constructorModule)
        if not variantModule or variantModule == script then
            return nil
        end

        const loaded, constructor = pcall(require, variantModule)
        if not loaded then
            warn(constructor)
            return nil
        end

        const success, result = pcall(constructor, scope, {
            ModifierStates = modifierStates
        })
        if success then
            return result
        else
            warn(result)
        end
        return nil
    end)

    -- Styling
    const gradient = scope:ScrollingGradient({
        ColorSequence = modifierStates.Gradient,
        StepTime = props.StepTime,
        Disabled = scope:Not(props.Animated)
    })
    const gradientRotation = scope:Switch(props.Animated)({
        Default = 90,
        [true] = 45
    })

    return scope:Frame(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip] or props.HasTooltip and loadTooltip and function(
            outerTooltipScope: typeof(scope)
        )
            const createTooltip = loadTooltip()
            const tooltipScope = innerScope(outerTooltipScope, Fusion, State, Components)
            return createTooltip(tooltipScope, modifierStates)
        end,

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {},

            Content = iconContent,

            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(modifierStates.HasIcon) then
                    return {
                        scope:New "ImageLabel" {
                            Size = UDim2.fromScale(56 / 48, 56 / 48),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = scope:Fallback(modifierStates.Icon, ""),
                            ImageTransparency = props.ImageTransparency,
                            ZIndex = -90,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = gradientRotation
                            }
                        },
                        scope:SoftGlow({
                            Size = UDim2.fromScale(1.5, 1.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageTransparency = props.ImageTransparency,
                            ZIndex = -100,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = gradientRotation
                            }
                        })
                    }
                end
                return nil
            end)
        }
    }))
end
