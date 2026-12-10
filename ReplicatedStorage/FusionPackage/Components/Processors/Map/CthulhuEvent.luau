local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    MapProcessor = MapProcessor
}

type Properties = MapProcessor.Properties & {
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:MapProcessor(props)
end

export type State = typeof(processor())
return processor
