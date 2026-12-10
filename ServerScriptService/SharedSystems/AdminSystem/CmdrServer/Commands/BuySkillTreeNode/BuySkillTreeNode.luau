return {
    Name = "BuySkillTreeNode",
    Aliases = { "BuySkillTreeNode", "PurchaseSkillTreeNode" },
    Description = "Buy a skill tree node for a player, granting XP for the cost if needed",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player"
        },
        {
            Type = "skillTree",
            Name = "Tree"
        },
        {
            Type = "string",
            Name = "Node",
            Description = "Node id (e.g. ChronoVoid)"
        },
        {
            Type = "boolean",
            Name = "MaxOut",
            Description = "Keep buying until the node is maxed (default true)",
            Optional = true
        }
    }
}
