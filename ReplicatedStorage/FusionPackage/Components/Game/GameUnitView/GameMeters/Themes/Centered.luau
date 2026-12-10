--[[

Centered

A meter that runs from MinValue below zero to MaxValue above it and fills from the middle:
FillGradient to the right, NegativeFillGradient to the left. Its text is the value alone.

--]]

const Package = script:FindFirstAncestor("FusionPackage")

const Fusion = require("@packages/Fusion")
const State = require(Package.State)
const Utils = require(Package.Utils)
const innerScope = Fusion.innerScope

const MeterProcessor = require(Package.Components.Processors.Meter)
const Components = {
    CenteredBar = require(Package.Components.Base.Bar.Centered)
}

type Properties = {
    MeterStates: MeterProcessor.State,
    [any]: any
}

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const meterStates = props.MeterStates

    return scope:CenteredBar(Utils.merge(props, {
        Progress = scope:Computed(function(use, _scope: typeof(scope))
            const value = use(meterStates.Value) or 0
            const limit = if value < 0 then math.abs(use(meterStates.MinValue) or 0) else use(meterStates.MaxValue) or 0
            return if limit > 0 then value / limit else 0
        end),
        PositiveGradient = meterStates.FillGradient,
        NegativeGradient = meterStates.NegativeFillGradient,
        Text = scope:Computed(function(use, _scope: typeof(scope))
            return `{Utils.formatNumber(use(meterStates.Value) or 0)}{use(meterStates.Suffix) or ""}`
        end)
    }))
end
