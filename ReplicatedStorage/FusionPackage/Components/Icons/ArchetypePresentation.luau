--[[

ArchetypePresentation

Renders an archetype icon without importing its tooltip. The public icon supplies the
optional tooltip factory, while tooltip previews use this presentation directly.

--]]

const Dependencies = require("../../Dependencies")
const Fusion = require("@packages/Fusion")
const Keys = require("../../Keys")
-- Retains the Sounds module's one-time reset of its child sounds.
require("../../Sounds")
const State = require("../../State")
const Utils = require("../../Utils")
const Children = Fusion.Children
const innerScope = Fusion.innerScope
const ArchetypeProcessor = require("../Processors/Archetype")
const Components = {
    ArchetypeProcessor = ArchetypeProcessor,
    Frame = require("../Base/Frame"),
    ScrollingGradient = require("../Effects/ScrollingGradient"),
    SoftGlow = require("../Decals/SoftGlow")
}

export type Properties = {
    ArchetypeStates: ArchetypeProcessor.State?,
    Archetype: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    StepTime: Fusion.UsedAs<number>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    Animated: boolean?,
    HasGlow: boolean?,

    [any]: any
}
export type TooltipFactory = (Fusion.Scope, Properties) -> Fusion.Child
const DefaultProperties = {
    Size = UDim2.fromOffset(48, 48),
    HasGlow = true
}

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: (() -> TooltipFactory)?)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    const archetypeInfo = scope:KeyOf(Dependencies.Information.Archetypes.ArchetypeData, props.Archetype)
    const hasArchetype = scope:IsValid(archetypeInfo)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasArchetype) then
            const icon = scope:KeyOf(archetypeInfo, "Image")
            const gradient = scope:KeyOf(archetypeInfo, "Gradient")

            const scrollingGradient = scope:ScrollingGradient({
                ColorSequence = scope:Fallback(props.Gradient, gradient),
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
                    return createTooltip(tooltipScope, props)
                end,

                [Children] = {
                    props[Children],

                    scope:New "UIAspectRatioConstraint" {},

                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(64 / 48, 64 / 48),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(icon, ""),
                        ImageTransparency = props.ImageTransparency,
                        ZIndex = -90,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient,
                            Rotation = gradientRotation
                        }
                    },
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(props.HasGlow) then
                            return scope:SoftGlow({
                                Size = UDim2.fromScale(1.5, 1.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = props.ImageTransparency,
                                ZIndex = -100,

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient,
                                    Rotation = gradientRotation
                                }
                            })
                        end
                        return nil
                    end)
                }
            }))
        end
        return nil
    end)
end
