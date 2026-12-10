return {
    Name = "SummerFishingSetStar",
    Aliases = { "SummerFishingSetStar" },
    Description = "Set FusionStar on placed units. Studio only.",
    Group = "Custom",
    Args = {
        {
            Type = "unit",
            Name = "Unit Name",
            Description = "Unit name, or All"
        },
        {
            Type = "integer",
            Name = "Star",
            Description = "1, 2, or 3"
        }
    }
}
