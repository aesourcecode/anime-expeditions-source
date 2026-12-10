return {
    Name = "SetBattlepassLevel",
    Aliases = { "SetBattlepassLevel" },
    Description = "Set Battlepass Level",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Player"
        },

        {
            Type = "integer",
            Name = "Level"
        }
    }
}
