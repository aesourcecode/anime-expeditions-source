local Package = script:FindFirstAncestor("FusionPackage") :: any
local Fusion = require("@packages/Fusion")
local MapProcessor = require(script.Parent)
local State = require(Package.State)
local Utils = require(Package.Utils)

-- The map shares the mode's name, so label it by stage type instead of "Soul Furnace Soul
-- Furnace"
return function(parentScope: Fusion.Scope, props: any)
    local scope = Fusion.innerScope(parentScope, Fusion, State)
    local states = MapProcessor(scope, props)
    return Utils.merge(states, {
        Label = "Infinite"
    })
end
