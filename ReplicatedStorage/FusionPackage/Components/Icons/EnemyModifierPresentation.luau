--[[

EnemyModifierPresentation

Renders an enemy modifier without importing its info panel. The public icon supplies an
optional two-stage tooltip loader; info previews render this presentation directly.

--]]

const Colors = require("../../Colors")
-- Initializes package dependencies before any processor or component module loads
require("../../Dependencies")
const Fusion = require("@packages/Fusion")
const Keys = require("../../Keys")
-- Retains the Sounds module's one-time reset of its child sounds.
require("../../Sounds")
const State = require("../../State")
const Utils = require("../../Utils")
const Children = Fusion.Children
const innerScope = Fusion.innerScope
const EnemyModifierProcessor = require("../Processors/EnemyModifier")
const Frame = require("../Base/Frame")
const Components = {
    EnemyModifierProcessor = EnemyModifierProcessor,
    Frame = Frame,
    ScrollingGradient = require("../Effects/ScrollingGradient"),
    SoftGlow = require("../Decals/SoftGlow")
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
    Position: index<Frame.Properties, "Position">,
    Rotation: index<Frame.Properties, "Rotation">,
    Size: index<Frame.Properties, "Size">,
    SizeConstraint: index<Frame.Properties, "SizeConstraint">,
    Visible: index<Frame.Properties, "Visible">,
    ZIndex: index<Frame.Properties, "ZIndex">,
    Modifier: index<EnemyModifierProcessor.Properties, "Modifier">,
    Values: index<EnemyModifierProcessor.Properties, "Values">,
    ModifierStates: EnemyModifierProcessor.State?,
    ImageTransparency: Fusion.UsedAs<number>?,
    Disabled: Fusion.UsedAs<boolean>?, -- On the enemy but doing nothing, e.g. cancelled regen.
    HasTooltip: boolean?,
    HasGlow: boolean?,
    [any]: any
}
export type TooltipFactory = (Fusion.Scope, EnemyModifierProcessor.State) -> Fusion.Child
const DefaultProperties = {
    Size = UDim2.fromOffset(48, 48),
    HasGlow = true,
    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: (() -> TooltipFactory)?)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    const modifierStates = props.ModifierStates or scope:EnemyModifierProcessor(props)
    const isHidden = scope:KeyOf(modifierStates.Info, "Hidden")

    -- Disabled modifiers are greyed out, still and faded.
    const colorSequence = scope:Computed(function(use)
        if use(props.Disabled) then
            return Colors.Gradients.Grey
        end
        return use(modifierStates.Gradient)
    end)
    const imageTransparency = scope:Computed(function(use)
        const transparency = use(props.ImageTransparency) or 0
        if use(props.Disabled) then
            return math.max(transparency, 0.45)
        end
        return transparency
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(isHidden) then
            const gradient = scope:ScrollingGradient({
                ColorSequence = colorSequence,
                StepTime = props.StepTime,
                Disabled = scope:Computed(function(use)
                    return not use(props.Animated) or use(props.Disabled) == true
                end)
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
                    Content = scope:Computed(function(use, scope: typeof(scope))
                        if use(modifierStates.HasIcon) then
                            return {
                                scope:New "ImageLabel" {
                                    Size = UDim2.fromScale(56 / 48, 56 / 48),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = scope:Fallback(modifierStates.Icon, ""),
                                    ImageTransparency = imageTransparency,
                                    ZIndex = -90,
                                    [Children] = scope:New "UIGradient" {
                                        Color = gradient,
                                        Rotation = gradientRotation
                                    }
                                },
                                Glow = scope:Computed(function(use, scope: typeof(scope))
                                    if use(props.HasGlow) then
                                        return scope:SoftGlow({
                                            Size = UDim2.fromScale(1.5, 1.5),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            ImageTransparency = imageTransparency,
                                            ZIndex = -100,
                                            [Children] = scope:New "UIGradient" {
                                                Color = gradient,
                                                Rotation = gradientRotation
                                            }
                                        })
                                    end
                                    return nil
                                end)
                            }
                        end
                        return nil
                    end)
                }
            }))
        end
        return nil
    end)
end
