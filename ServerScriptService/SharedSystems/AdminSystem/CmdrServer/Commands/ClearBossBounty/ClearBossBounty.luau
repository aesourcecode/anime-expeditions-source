return {
    Name = "ClearBossBounty",
    Aliases = { "ClearBossBounty", "ClearBounty" },
    Description = "Clear the player's active Boss Bounty",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player whose bounty to clear"
        }
    }
}
