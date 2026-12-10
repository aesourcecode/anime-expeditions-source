local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local CircularMeter = require(Package.Components.Base.CircularMeter)
local CounterProcessor = require(Package.Components.Processors.Counter)
local Components = {
    CircularMeter = require(Package.Components.Base.CircularMeter),
    CounterProcessor = require(Package.Components.Processors.Counter)
}

export type Properties = CircularMeter.Properties & {
    CounterStates: CounterProcessor.State?,
    HideText: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    BackgroundTransparency = 1,
    Color = Colors.White,
    Thickness = 8,
    StrokeThickness = 3,
    CornerRadius = UDim.new(1, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local counterStates: CounterProcessor.State = props.CounterStates
    local isTextHidden = scope:Fallback(props.HideText, false)

    return scope:CircularMeter(Utils.merge(props, {
        Color = counterStates.FillColor,
        Progress = counterStates.Progress,
        Paused = counterStates.IsPaused,
        Text = scope:Switch(isTextHidden)({
            [false] = counterStates.Text
        })
    }))
end
