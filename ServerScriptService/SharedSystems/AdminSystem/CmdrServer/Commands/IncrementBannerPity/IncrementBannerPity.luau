return {
    Name = "IncrementBannerPity",
    Aliases = { "IncrementBannerPity", "AddBannerPity" },
    Description = "Increment Banner Pity",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "string",
            Name = "BannerId"
        },

        {
            Type = "integer",
            Name = "Amount"
        }
    }
}
