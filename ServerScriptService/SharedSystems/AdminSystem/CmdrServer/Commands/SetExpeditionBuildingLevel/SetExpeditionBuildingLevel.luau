return {
    Name = "SetExpeditionBuildingLevel",
    Aliases = { "SetExpeditionBuildingLevel" },
    Description = "Set the level of the specified expedition building",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },
        {
            Type = "expeditionBuildingType",
            Name = "Building Names",
            Description = "Targeted Expedition buildings (add commas for multiple)"
        },
        {
            Type = "integer",
            Name = "Upgrade Level"
        }
    }
}
