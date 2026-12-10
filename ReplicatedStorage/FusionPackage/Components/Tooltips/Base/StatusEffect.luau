local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StatusEffectProcessor = require(Package.Components.Processors.StatusEffect)
const StatusEffectPresentation = require("../../Icons/StatusEffectPresentation")
const SplitTextLabel = require("../../Base/SplitTextLabel")
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require("../../Effects/ScrollingGradient"),
    StatusEffectIcon = StatusEffectPresentation,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = SplitTextLabel
}

type Properties = {
    StatusEffectStates: StatusEffectProcessor.State,
    Processors: SplitTextLabel.ProcessorCollection,
    -- An enemy's live stacks, for effects that stack in place
    Stacks: Fusion.UsedAs<{ Stacks: number, Factor: number, Capped: boolean }?>?,
    [any]: any
}

const function StatusEffectTooltip(scope: Fusion.Scope, props: Properties)
    assert(type(props.Processors) == "table", "Status effect tooltips require a processor collection.")
    local scope = innerScope(scope, Fusion, State, Components)
    const function loadPreviewTooltip(): StatusEffectPresentation.TooltipFactory
        return function(tooltipScope, previewProps, effectStates)
            return StatusEffectTooltip(tooltipScope, {
                Size = UDim2.fromOffset(360, 0),
                StatusEffectStates = effectStates,
                Stacks = previewProps.Stacks,
                Processors = props.Processors
            })
        end
    end

    local effectStates = props.StatusEffectStates
    local hasIcon = scope:Computed(function(use)
        local icon = use(effectStates.Icon) or ""
        return icon ~= ""
    end)

    return scope:BaseTooltip({
        Title = effectStates.Name,
        Subtitle = effectStates.Type,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = effectStates.Gradient
        }),
        -- Description = effectStates.Description,
        Gradient = effectStates.Gradient,

        Content = {
            scope:SplitTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = effectStates.Description,
                TextSize = 18,
                TextTransparency = 0.35,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextWrapped = true,

                Processors = props.Processors
            })
        },
        PreviewContent = scope:Computed(function(use, scope: typeof(scope))
            if not use(hasIcon) then
                return
            end

            return {
                scope:StatusEffectIcon({
                    Size = UDim2.fromOffset(64, 64),
                    StatusEffectStates = effectStates,
                    Animated = true
                }, loadPreviewTooltip)
            }
        end),

        Labels = {
            {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local info = use(props.Stacks)
                    if not info then
                        return
                    end
                    if info.Capped then
                        return "Max Stacks"
                    end
                    return `{info.Stacks} {if info.Stacks == 1 then "Stack" else "Stacks"}`
                end)
            },
            {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local info = use(props.Stacks)
                    if info then
                        return `{Utils.formatNumber(info.Factor, 2)}x Damage Factor`
                    end
                end)
            },
            {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local cooldown = use(effectStates.Cooldown)
                    if cooldown then
                        return `{Utils.formatNumber(cooldown)}s Cooldown`
                    end
                end)
            },
            {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local applyCap = use(effectStates.ApplyCap)
                    if applyCap then
                        return `Max {applyCap}x per Enemy`
                    end
                end)
            },
            {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local isStun = use(effectStates.Stun)
                    if isStun then
                        return "Stuns"
                    end
                end)
            },
            {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local isReverse = use(effectStates.Reverse)
                    if isReverse then
                        return "Reverses"
                    end
                end)
            }
        }
    })
end

return StatusEffectTooltip
