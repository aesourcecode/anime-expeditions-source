return {
    Name = "EquipPlayerAccessory",
    Aliases = { "EquipPlayerAccessory" },
    Description = "Equip player accessory",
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
            Description = "Accessory to equip"
        }
    }
}
