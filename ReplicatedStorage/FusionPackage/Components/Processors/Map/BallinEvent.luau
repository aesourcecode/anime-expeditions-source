local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local Components = {
    TrialProcessor = require(Package.Components.Processors.Map.Trial)
}

local function processor(scope: Fusion.Scope, queueData: Fusion.UsedAs<Types.QueueData?>)
    local scope = innerScope(scope, Fusion, State, Components)
    return scope:TrialProcessor(queueData)
end

export type State = typeof(processor())
return processor
