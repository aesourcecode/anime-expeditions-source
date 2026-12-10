return {
    Name = "FourthGateReset",
    Aliases = { "fourthgate-reset" },
    Description = "Removes a player's 4th Gate run (does not refund the item)",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        }
    }
}
