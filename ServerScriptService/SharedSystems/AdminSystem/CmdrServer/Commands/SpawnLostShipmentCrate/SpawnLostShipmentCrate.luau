return {
    Name = "SpawnLostShipmentCrate",
    Aliases = { "SpawnLostShipmentCrate" },
    Description = "Force-spawn a Lost Shipment crate for a player",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        }
    }
}
