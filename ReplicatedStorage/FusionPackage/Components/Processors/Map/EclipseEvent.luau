local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = {
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    local mapStates = scope:MapProcessor(props)
    return Utils.merge(mapStates, {
        Rewards = {
            { Asset = "RedemptionGriffithShard" },
            { Asset = "SacrificeGriffithShard" }
        }
    })
end

export type State = typeof(processor())
return processor
