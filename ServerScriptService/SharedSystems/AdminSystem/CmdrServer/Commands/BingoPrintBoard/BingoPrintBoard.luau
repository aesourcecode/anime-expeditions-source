return {
    Name = "BingoPrintBoard",
    Aliases = { "BingoPrintBoard", "BingoBoard" },
    Description = "Print the bingo board in a readable format",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to inspect",
            Optional = true
        }
    }
}
