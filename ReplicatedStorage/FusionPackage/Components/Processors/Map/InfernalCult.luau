local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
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

    -- The encounter uses event waves on a rotating Story map.
    local mapParameters = scope:Computed(function(use)
        local mapInfo = Dependencies.Information.Maps:GetMapData("Event", "InfernalCult")
        return Utils.merge(use(props) or {}, {
            MapInfo = mapInfo,
            ActInfo = mapInfo
        })
    end)
    local mapStates = scope:MapProcessor(mapParameters)
    return Utils.merge(mapStates, {
        Difficulties = { "Hard" }
    })
end

export type State = typeof(processor())
return processor
