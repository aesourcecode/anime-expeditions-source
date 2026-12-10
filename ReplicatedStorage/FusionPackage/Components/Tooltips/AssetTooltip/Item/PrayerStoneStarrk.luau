local Package = script:FindFirstAncestor("FusionPackage")

local Utils = require(Package.Utils)
local ItemTooltip = require(script.Parent)

return function(scope, props)
    return ItemTooltip(
        scope,
        Utils.merge(props, {
            Description = "Automatically uses one stone on your next eligible Rift win to guarantee its featured unit.",
            Labels = Utils.merge(props.Labels or {}, {
                [3] = { Text = "Kept on losses · Pity preserved" }
            })
        })
    )
end
