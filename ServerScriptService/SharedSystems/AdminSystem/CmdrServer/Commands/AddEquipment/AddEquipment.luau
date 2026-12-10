return {
    Name = "AddEquipment",
    Aliases = { "AddEquipment" },
    Description = "Add Equipment",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "equipment",
            Name = "Equipment Name"
        },

        {
            Type = "equipmentQualityType",
            Name = "Quality",
            Optional = true
        }
    }
}
