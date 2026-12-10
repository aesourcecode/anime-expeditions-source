local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    TimerProcessor = require(Package.Components.Processors.Timer)
}

export type TimerData = {
    StartTime: number?,
    Interval: number?,
    Paused: number?,

    DisplayName: string?,
    Hidden: boolean?,

    -- Styling
    FillColor: (string | Color3)?,
    FillGradient: (string | ColorSequence)?,
    TooltipTitle: string?,
    TooltipDescription: string?
}

-- `unitTime`: the time on the unit's own clock (GameUnitTime), which its timers are
-- stamped on
local function processor(scope: Fusion.Scope, data: Fusion.UsedAs<TimerData>?, unitTime: Fusion.UsedAs<number?>?)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Styling
    local displayName = scope:KeyOf(data, "DisplayName")
    local isHidden = scope:KeyOf(data, "Hidden")

    local passive = scope:KeyOf(data, "Passive")
    local tooltipTitle = scope:KeyOf(data, "TooltipTitle")
    local tooltipDescription = scope:KeyOf(data, "TooltipDescription")
    local hasTitledTooltip = scope:IsValid(tooltipDescription)

    local fillColorName = scope:KeyOf(data, "FillColor")
    local fillGradientName = scope:KeyOf(data, "FillGradient")

    local fillGradient =
        scope:Fallback(scope:KeyOf(Colors.Gradients, fillGradientName), fillGradientName, Colors.Gradients.White)
    local fillColor = scope:Fallback(
        scope:KeyOf(Colors, fillColorName),
        fillColorName,
        scope:KeyOf(fillGradient, "Keypoints", 1, "Value")
    )

    local timerStates = scope:TimerProcessor({
        StartTime = scope:KeyOf(data, "StartTime"),
        Duration = scope:KeyOf(data, "Interval"),
        PauseTime = scope:KeyOf(data, "Paused"),
        Now = unitTime
    })
    return Utils.merge(timerStates, {
        DisplayName = displayName,
        Hidden = isHidden,

        Passive = passive,
        TooltipTitle = tooltipTitle,
        TooltipDescription = tooltipDescription,
        HasTitledTooltip = hasTitledTooltip,
        FillColor = fillColor,
        FillGradient = fillGradient
    })
end

export type State = typeof(processor())
return processor
