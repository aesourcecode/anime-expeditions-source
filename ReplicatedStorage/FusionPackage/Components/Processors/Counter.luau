local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

type Properties = {}

local function processor(scope: Fusion.Scope, data: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, State)

    local value = scope:TKeyOf(data, { "Value" }, 0)
    local maxValue = scope:TKeyOf(data, { "MaxValue" }, 1)
    local displayName = scope:KeyOf(data, "DisplayName")
    local isHidden = scope:KeyOf(data, "Hidden")
    local isPaused = scope:KeyOf(data, "Paused")

    local passive = scope:KeyOf(data, "Passive")
    local tooltipTitle = scope:KeyOf(data, "TooltipTitle")
    local tooltipDescription = scope:KeyOf(data, "TooltipDescription")
    local hasTitledTooltip = scope:IsValid(tooltipDescription)

    local fillColorName = scope:KeyOf(data, "FillColor")
    local fillGradientName = scope:KeyOf(data, "FillGradient")

    local fillGradient = scope:Fallback(scope:KeyOf(Colors.Gradients, fillGradientName), fillGradientName)
    local fillColor = scope:Fallback(
        scope:KeyOf(Colors, fillColorName),
        fillColorName,
        scope:KeyOf(fillGradient, "Keypoints", 1, "Value")
    )

    local progress = scope:Computed(function(use, scope: typeof(scope))
        local value = use(value) or 0
        local maxValue = use(maxValue) or 1
        return value / maxValue
    end)

    -- Formatting
    local formatting = scope:KeyOf(data, "Formatting")
    local suffix = scope:KeyOf(data, "Suffix")
    local text = scope:Computed(function(use, scope: typeof(scope))
        local value = use(value) or 0
        local maxValue = use(maxValue) or 1
        local formatting = use(formatting) or "Format"

        if formatting == "Format" then
            return `{Utils.formatNumber(value)}/{Utils.formatNumber(maxValue)}`
        else
            return `{Utils.convertNumber(value)}/{Utils.convertNumber(maxValue)}`
        end
    end)

    return {
        Data = data,
        Value = value,
        MaxValue = maxValue,
        DisplayName = displayName,
        Hidden = isHidden,
        IsPaused = scope:IsValid(isPaused),

        Progress = progress,
        Text = text,
        Formatting = formatting,
        Suffix = suffix,

        Passive = passive,
        TooltipTitle = tooltipTitle,
        TooltipDescription = tooltipDescription,
        HasTitledTooltip = hasTitledTooltip,

        FillColor = fillColor,
        FillGradient = fillGradient
    }
end

export type State = typeof(processor())
return processor
