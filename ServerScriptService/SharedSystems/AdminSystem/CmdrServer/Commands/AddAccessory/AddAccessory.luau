return {
    Name = "AddAccessory",
    Aliases = { "AddAccessory" },
    Description = "Add Accessory",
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
            Description = "Accessory to add"
        }
    }
}
