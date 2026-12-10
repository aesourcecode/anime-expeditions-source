local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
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

    -- Preserve the underlying map, rewards and gameplay identity.
    local mapStates = scope:MapProcessor(props)
    local riftName = scope:KeyOf(props, "RiftName")
    local riftDisplayName =
        scope:TKeyOf(Dependencies.Information.Rifts.List, { "KaijuEventRift", "DisplayName" }, "Monster's Rift")
    local gamemodeDisplayName = scope:Computed(function(use)
        if use(riftName) == "KaijuEventRift" then
            return use(riftDisplayName)
        end
        return use(mapStates.GamemodeDisplayName)
    end)
    local label = scope:Computed(function(use)
        if use(riftName) == "KaijuEventRift" then
            return `{use(mapStates.DisplayName)} - {use(riftDisplayName)}`
        end
        return use(mapStates.Label)
    end)

    return Utils.merge(mapStates, {
        GamemodeDisplayName = gamemodeDisplayName,
        Label = label
    })
end

export type State = typeof(processor())
return processor
