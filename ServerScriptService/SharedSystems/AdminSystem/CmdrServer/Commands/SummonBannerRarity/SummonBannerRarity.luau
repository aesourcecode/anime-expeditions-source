return {
    Name = "SummonBannerRarity",
    Aliases = { "SummonBannerRarity" },
    Description = "Summon a rarity from the specified banner",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "banner",
            Name = "Banner ID",
            Description = "Summon Banner"
        },

        {
            Type = "rarity",
            Name = "Result Rarity",
            Description = "Summon Rarity"
        }
    }
}
