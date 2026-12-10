return {
    Name = "AddBattlepassExp",
    Aliases = { "AddBattlepassExp" },
    Description = "Add Battlepass Exp",
    Group = "Custom",

    Args = {
        {
            Type = "player",
            Name = "Player"
        },

        {
            Type = "battlepass",
            Name = "Battlepass Name"
        },

        {
            Type = "integer",
            Name = "Exp"
        }
    }
}
