local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

type Properties = {
    Data: Fusion.UsedAs<Types.MeterData>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, State)

    local value = scope:KeyOf(props.Data, "Value")
    local maxValue = scope:KeyOf(props.Data, "MaxValue")
    local minValue = scope:KeyOf(props.Data, "MinValue")
    local displayName = scope:KeyOf(props.Data, "DisplayName")
    local isHidden = scope:KeyOf(props.Data, "Hidden")

    local passive = scope:KeyOf(props.Data, "Passive")
    local tooltipTitle = scope:KeyOf(props.Data, "TooltipTitle")
    local tooltipDescription = scope:KeyOf(props.Data, "TooltipDescription")
    local hasTitledTooltip = scope:IsValid(tooltipDescription)

    local fillColorName = scope:KeyOf(props.Data, "FillColor")
    local fillGradientName = scope:KeyOf(props.Data, "FillGradient")
    local negativeFillGradientName = scope:KeyOf(props.Data, "NegativeFillGradient")

    local fillColor = scope:Fallback(scope:KeyOf(Colors, fillColorName), fillColorName)
    local fillGradient = scope:Fallback(scope:KeyOf(Colors.Gradients, fillGradientName), fillGradientName)
    local negativeFillGradient =
        scope:Fallback(scope:KeyOf(Colors.Gradients, negativeFillGradientName), negativeFillGradientName)

    local progress = scope:Computed(function(use, scope: typeof(scope))
        local value = use(value) or 0
        local maxValue = use(maxValue) or 1
        return value / maxValue
    end)

    -- Formatting
    local formatting = scope:KeyOf(props.Data, "Formatting")
    local suffix = scope:KeyOf(props.Data, "Suffix")
    local text = scope:Computed(function(use, scope: typeof(scope))
        local value = use(value) or 0
        local maxValue = use(maxValue) or 1
        local displayName = use(displayName) or "Charge"
        local formatting = use(formatting) or "Format"
        local suffix = use(suffix) or ""

        if formatting == "Format" then
            return `{Utils.formatNumber(value)}{suffix}/{Utils.formatNumber(maxValue)}{suffix} {displayName}`
        else
            return `{Utils.convertNumber(value)}{suffix}/{Utils.convertNumber(maxValue)}{suffix} {displayName}`
        end
    end)

    return {
        Data = props.Data,
        Value = value,
        MaxValue = maxValue,
        MinValue = minValue,
        DisplayName = displayName,
        Hidden = isHidden,

        Progress = progress,
        Text = text,
        Formatting = formatting,
        Suffix = suffix,

        Passive = passive,
        TooltipTitle = tooltipTitle,
        TooltipDescription = tooltipDescription,
        HasTitledTooltip = hasTitledTooltip,

        FillColor = fillColor,
        FillGradient = fillGradient,
        NegativeFillGradient = negativeFillGradient
    }
end

export type State = typeof(processor())
return processor
