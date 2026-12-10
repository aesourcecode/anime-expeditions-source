return {
    Name = "AddFishingRod",
    Aliases = { "AddFishingRod" },
    Description = "Add Fishing Rod",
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
            Description = "Targets all rods with the specified name"
        }
    }
}
