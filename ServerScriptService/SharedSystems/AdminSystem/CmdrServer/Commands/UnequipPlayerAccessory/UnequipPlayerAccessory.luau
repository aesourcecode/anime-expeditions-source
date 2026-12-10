return {
    Name = "UnequipPlayerAccessory",
    Aliases = { "UnequipPlayerAccessory" },
    Description = "Unequip player accessory",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "accessory",
            Name = "Accessory Name",
            Description = "Accessory to unequip"
        }
    }
}
