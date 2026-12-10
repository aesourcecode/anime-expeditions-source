local Package = script:FindFirstAncestor("FusionPackage")

local Processor = require(Package.Components.Processors.RiftStatus)
local RiftStatus = require(Package.Components.Menu.PartyView.RiftStatus)

return function(scope, props)
    return RiftStatus(scope, {
        Status = Processor(scope, { Rewards = props.MapStates.Rewards }),
        LayoutOrder = 15
    })
end
