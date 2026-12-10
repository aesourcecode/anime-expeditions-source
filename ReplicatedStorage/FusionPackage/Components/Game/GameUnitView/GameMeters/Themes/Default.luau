local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local LabeledBar = require(Package.Components.Base.Bar.Labeled)
local MeterProcessor = require(Package.Components.Processors.Meter)
local Components = {
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    MeterProcessor = require(Package.Components.Processors.Meter)
}

type Properties = LabeledBar.Properties & {
    MeterStates: MeterProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 12),
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
    TextSize = 20,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    IdleShine = true,
    BounceOnProgress = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local meterStates = props.MeterStates

    return scope:LabeledBar(Utils.merge(props, {
        Progress = meterStates.Progress,
        Color = meterStates.FillColor,
        Gradient = meterStates.FillGradient,
        Text = meterStates.Text
    }))
end
