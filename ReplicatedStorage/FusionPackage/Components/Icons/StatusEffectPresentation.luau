--[[

StatusEffectPresentation

Renders a status effect icon with an injected lazy tooltip loader. Tooltip previews use
this presentation directly, keeping the public icon out of their import graph.

--]]

const Colors = require("../../Colors")
const Fusion = require("@packages/Fusion")
const Keys = require("../../Keys")
const State = require("../../State")
const Utils = require("../../Utils")
const Children = Fusion.Children
const peek = Fusion.peek
const innerScope = Fusion.innerScope
const StatusEffectProcessor = require("../Processors/StatusEffect")
const Components = {
    Block = require("../Base/Block"),
    Frame = require("../Base/Frame"),
    ScrollingGradient = require("../Effects/ScrollingGradient"),
    StatusEffectProcessor = StatusEffectProcessor,
    SoftGlow = require("../Decals/SoftGlow"),
    StyledTextLabel = require("../Base/StyledTextLabel")
}

export type Properties = {
    StatusEffectStates: StatusEffectProcessor.State?,
    Effect: Fusion.UsedAs<string>?,
    Count: Fusion.UsedAs<number>?,
    -- For effects that stack in place (one instance). Shows a numeral instead of the
    -- Count badge while set.
    Stacks: Fusion.UsedAs<{ Stacks: number, Factor: number, Capped: boolean }?>?,
    StepTime: Fusion.UsedAs<number>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    HasGlow: Fusion.UsedAs<boolean>?,
    Animated: boolean?,
    [any]: any
}
export type TooltipFactory = (Fusion.Scope, Properties, StatusEffectProcessor.State) -> Fusion.Child
const DefaultProperties = {
    Size = UDim2.fromOffset(48, 48),
    HasGlow = true
}
const ROMAN_NUMERALS = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }
const CAPPED_GLOW_MIN_SIZE = 2.6
const CAPPED_GLOW_MAX_SIZE = 3.4
const CAPPED_GLOW_PERIOD = 1.2

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: () -> TooltipFactory)
    assert(type(loadTooltip) == "function", "Status effect icons require a tooltip loader.")
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    const effectStates = props.StatusEffectStates or scope:StatusEffectProcessor(props)
    const hasIcon = scope:IsValid(effectStates.Icon, "string")

    -- Stacks show a numeral from I, none at zero. Otherwise show the count from x2.
    const stackCount = scope:KeyOf(props.Stacks, "Stacks")
    const isCapped = scope:Computed(function(use)
        const info = use(props.Stacks)
        return info ~= nil and info.Capped == true
    end)
    const numeralText = scope:Computed(function(use)
        const stacks = use(stackCount) or 0
        if stacks < 1 then
            return nil
        end
        return ROMAN_NUMERALS[stacks] or tostring(stacks)
    end)
    const badgeText = scope:Computed(function(use)
        if use(props.Stacks) then
            return nil
        end

        const count = use(props.Count) or 0
        if count > 1 then
            return string.format("x%i", count)
        end
        return nil
    end)
    const hasCount = scope:Computed(function(use)
        return use(badgeText) ~= nil
    end)

    -- Bounce on gains, not resets or the first value. Critical damping avoids overshoot.
    const bounceOffset = scope:Spring(scope:Value(0), 20, 1)
    local lastStacks = peek(stackCount)
    table.insert(
        scope,
        scope:Observer(stackCount):onChange(function()
            const stacks = peek(stackCount)
            if stacks and lastStacks and stacks > lastStacks then
                bounceOffset:addVelocity(-16)
            end
            lastStacks = stacks
        end)
    )
    const iconPosition = scope:Computed(function(use)
        return UDim2.fromScale(0.5, 0.5 + use(bounceOffset))
    end)
    const badgePosition = scope:Computed(function(use)
        return UDim2.fromScale(0.75, 0.725 + use(bounceOffset))
    end)
    const numeralPosition = scope:Computed(function(use)
        return UDim2.fromScale(0.05, 0.95 + use(bounceOffset))
    end)

    const gradient = scope:ScrollingGradient({
        ColorSequence = effectStates.Gradient,
        StepTime = props.StepTime,
        Disabled = scope:Not(props.Animated)
    })
    const gradientRotation = scope:Switch(props.Animated)({
        Default = 90,
        [true] = 45
    })

    return scope:Frame(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip] or function(outerTooltipScope: typeof(scope))
            const createTooltip = loadTooltip()
            const tooltipScope = innerScope(outerTooltipScope, Fusion, State, Components)
            return createTooltip(tooltipScope, props, effectStates)
        end,

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {},

            scope:New "ImageLabel" {
                Size = UDim2.fromScale(64 / 48, 64 / 48),
                Position = iconPosition,
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = scope:Fallback(effectStates.Icon, ""),
                ImageTransparency = props.ImageTransparency,
                ZIndex = -90,

                [Children] = scope:New "UIGradient" {
                    Color = gradient,
                    Rotation = gradientRotation
                }
            },
            -- Capped glow remains visible even when ordinary icon animation is disabled.
            scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) and use(isCapped) then
                    const clock = scope:OsClock()
                    const pulse = scope:Computed(function(use)
                        return (1 - math.cos(use(clock) * 2 * math.pi / CAPPED_GLOW_PERIOD)) / 2
                    end)

                    return scope:SoftGlow({
                        Size = scope:Computed(function(use)
                            const size = CAPPED_GLOW_MIN_SIZE
                                + (CAPPED_GLOW_MAX_SIZE - CAPPED_GLOW_MIN_SIZE) * use(pulse)
                            return UDim2.fromScale(size, size)
                        end),
                        Position = iconPosition,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageTransparency = scope:Computed(function(use)
                            const transparency = use(props.ImageTransparency) or 0
                            return transparency + (1 - transparency) * 0.4 * (1 - use(pulse))
                        end),
                        ZIndex = -100,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = effectStates.Gradient,
                                StepTime = props.StepTime
                            }),
                            Rotation = 45
                        }
                    })
                end
            end),
            scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) and use(props.HasGlow) and not use(isCapped) then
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
            end),
            Numeral = scope:Computed(function(use, scope: typeof(scope))
                if use(numeralText) then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(0.65, 0.5),
                        Position = numeralPosition,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Text = numeralText,
                        TextScaled = true,
                        TextGradient = Colors.Gradients.Gold,
                        TextTransparency = props.ImageTransparency,
                        StrokeThickness = props.StrokeThickness,
                        StrokeTransparency = props.ImageTransparency,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        FontFace = props.FontFace,
                        RichText = false,
                        ZIndex = 10
                    })
                end
            end),
            TextContainer = scope:Computed(function(use, scope: typeof(scope))
                if use(hasCount) then
                    return scope:Block({
                        Size = UDim2.new(0.65, 0, 0.5, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = badgePosition,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        ZIndex = 10,

                        [Children] = {
                            Count = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasCount) then
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 1),
                                        Text = badgeText,
                                        TextScaled = true,
                                        TextGradient = scope:Output(Utils.overlay, effectStates.Gradient),
                                        TextTransparency = props.ImageTransparency,
                                        StrokeThickness = props.StrokeThickness,
                                        StrokeTransparency = props.ImageTransparency,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        FontFace = props.FontFace,
                                        RichText = false,
                                        LayoutOrder = 10
                                    })
                                end
                            end)
                        }
                    })
                end
            end)
        }
    }))
end
