local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player)
    local event = Nodes.EVENT_GET:InvokeSelf("LostShipmentEvent")
    if not event then
        return "Lost Shipment event is not initialized"
    end

    event:SpawnCrateForPlayer(player)
    return `Requested a Lost Shipment crate spawn for {player.Name}`
end
