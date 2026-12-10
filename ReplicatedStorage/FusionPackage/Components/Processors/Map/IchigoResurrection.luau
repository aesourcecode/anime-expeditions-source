local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local TrialProcessor = require(script.Parent.Trial)
local Types = require(Package.Types)

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Types.QueueData?>)
    local states = TrialProcessor(scope, props)
    states.Gamemode = "IchigoResurrection"
    states.GamemodeGradient = Constants.GamemodeGradients.Trial
    return states
end

export type State = typeof(processor())
return processor
