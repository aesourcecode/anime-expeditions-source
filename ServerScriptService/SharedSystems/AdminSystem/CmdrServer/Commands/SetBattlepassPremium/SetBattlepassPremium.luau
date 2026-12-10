return {
    Name = "SetBattlepassPremium",
    Aliases = { "SetBattlepassPremium" },
    Description = "Set whether or not the Battlepass is premium",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Player"
        },
        {
            Type = "boolean",
            Name = "Premium"
        }
    }
}
