--[[

EnemyResistancePresentation

Renders enemy resistance without importing its info panel. The public icon supplies an
optional two-stage tooltip loader; info previews render this presentation directly.

--]]

const Colors = require("../../Colors")
-- Initializes package dependencies before any processor or component module loads
require("../../Dependencies")
const Fusion = require("@packages/Fusion")
const Images = require("../../Images")
const Keys = require("../../Keys")
-- Retains the Sounds module's one-time reset of its child sounds.
require("../../Sounds")
const State = require("../../State")
const Utils = require("../../Utils")
const Children = Fusion.Children
const innerScope = Fusion.innerScope
const ArchetypeProcessor = require("../Processors/Archetype")
const ElementProcessor = require("../Processors/Element")
const Components = {
    ArchetypeProcessor = ArchetypeProcessor,
    ElementProcessor = ElementProcessor,
    Frame = require("../Base/Frame"),
    Icon_26px = require("./Icon_26px"),
    ScrollingGradient = require("../Effects/ScrollingGradient"),
    SoftGlow = require("../Decals/SoftGlow"),
    StyledTextLabel = require("../Base/StyledTextLabel")
}

export type TypeStates = Fusion.UsedAs<ElementProcessor.State | ArchetypeProcessor.State>
export type Properties = {
    ResistanceType: Fusion.UsedAs<string>,
    ResistanceAmount: Fusion.UsedAs<number>,
    TypeStates: TypeStates?,
    ImageTransparency: Fusion.UsedAs<number>?,
    Animated: boolean?,
    IsSimple: boolean?,
    HasTooltip: boolean?,
    HasGlow: boolean?,
    [any]: any
}
export type TooltipFactory = (Fusion.Scope, TypeStates, Properties) -> Fusion.Child
const DefaultProperties = {
    Size = UDim2.fromOffset(48, 48),
    HasGlow = true,
    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: (() -> TooltipFactory)?)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    local typeStates = props.TypeStates
    if not typeStates then
        const elementStates = scope:ElementProcessor({ Element = props.ResistanceType })
        const archetypeStates = scope:ArchetypeProcessor({ Archetype = props.ResistanceType })
        typeStates = scope:Switch(elementStates.HasElement)({
            [true] = elementStates,
            [false] = archetypeStates
        })
    end
    const icon = scope:KeyOf(typeStates, "Icon")
    const hasIcon = scope:IsValid(icon, "string")

    const gradient = scope:ScrollingGradient({
        ColorSequence = scope:KeyOf(typeStates, "Gradient"),
        Disabled = scope:Not(props.Animated)
    })
    const gradientRotation = scope:Switch(props.Animated)({
        Default = 90,
        [true] = 45
    })
    const isBuff = scope:IsLessThan(props.ResistanceAmount, 0)
    const buffGradient = scope:Switch(isBuff)({
        Default = Colors.Gradients.SolidWhite,
        [true] = Colors.Gradients.Green,
        [false] = Colors.Gradients.BrightRed
    })

    return scope:Frame(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip] or props.HasTooltip and loadTooltip and function(
            outerTooltipScope: typeof(scope)
        )
            const createTooltip = loadTooltip()
            const tooltipScope = innerScope(outerTooltipScope, Fusion, State, Components)
            return createTooltip(tooltipScope, typeStates, props)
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
                    Color = gradient,
                    Rotation = gradientRotation
                }
            },
            scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) and use(props.HasGlow) then
                    return scope:SoftGlow({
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
                end
                return nil
            end),
            ValueText = scope:Computed(function(use, scope: typeof(scope))
                if use(props.IsSimple) == true then
                    return nil
                end
                return scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0.35),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.new(0.5, 0, 0.8, 0),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Text = scope:Computed(function(use)
                        const resistanceAmount = use(props.ResistanceAmount) or 0
                        const rounded = Utils.roundNumber(1 - resistanceAmount / 100, 2)
                        return `{rounded}x`
                    end),
                    TextScaled = true,
                    TextGradient = buffGradient,
                    TextTransparency = props.ImageTransparency,
                    StrokeThickness = props.StrokeThickness,
                    StrokeTransparency = props.ImageTransparency,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    ZIndex = 10
                })
            end),
            ValueIcon = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.IsSimple) then
                    return nil
                end
                return scope:Icon_26px({
                    Size = UDim2.fromScale(0.6, 0.6),
                    Position = UDim2.new(0.75, 0, 0.75, 0),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Icon = Images.Icons_26px.Upgrade,
                    MirrorYAxis = scope:Not(isBuff),
                    ImageGradient = buffGradient,
                    ZIndex = 10
                })
            end)
        }
    }))
end
