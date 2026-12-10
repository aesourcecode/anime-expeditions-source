return {
    Name = "SpamPlaceUnit",
    Aliases = { "SpamPlaceUnit", "ExploitPlaceSpam" },
    Description = "Spam place/phantom requests to repro placement-limit races. Use Race mode to force a yield window between CanPlace and PlaceUnit.",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player to spam place for",
            Optional = true
        },
        {
            Type = "number",
            Name = "SlotIndex",
            Description = "Hotbar slot index (1-based)",
            Optional = true
        },
        {
            Type = "number",
            Name = "Count",
            Description = "How many concurrent attempts",
            Optional = true
        },
        {
            Type = "string",
            Name = "Mode",
            Description = "Request | Race | Phantom (default Race)",
            Optional = true
        }
    }
}
