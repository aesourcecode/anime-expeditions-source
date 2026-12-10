return {
    Name = "EquipFishingRod",
    Aliases = { "EquipFishingRod" },
    Description = "Equip Fishing Rod",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "fishingrod",
            Name = "Rod Name",
            Description = "Attempts to equip a fishing rod with this name"
        }
    }
}
