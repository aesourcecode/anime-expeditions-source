local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local CounterMeter = require(Package.Components.Base.CircularMeter.Counter)
local CounterProcessor = require(Package.Components.Processors.Counter)
local Components = {
    CounterMeter = require(Package.Components.Base.CircularMeter.Counter),
    CounterProcessor = require(Package.Components.Processors.Counter)
}

type Properties = CounterMeter.Properties & {
    CounterStates: CounterProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local counterStates: CounterProcessor.State = props.CounterStates

    -- Styling
    return scope:CounterMeter(Utils.merge(props, {
        Color = counterStates.FillColor
    }))
end
