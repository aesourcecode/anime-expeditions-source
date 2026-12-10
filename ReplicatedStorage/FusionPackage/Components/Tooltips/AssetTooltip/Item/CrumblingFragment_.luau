local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Components = {
    ItemTooltip = require(script.Parent),
    ActUnlockProcessor = require(Package.Components.Processors.ActUnlock)
}
return function(scope, props)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local states = scope:ActUnlockProcessor({ Item = "CrumblingFragment" })
    return scope:ItemTooltip(Utils.merge(props, {
        Description = states.Description,
        Labels = Utils.merge(props.Labels or {}, {
            [3] = { Text = states.Source }
        })
    }))
end
