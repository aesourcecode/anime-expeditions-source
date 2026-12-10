return {
    Name = "AddPortal",
    Aliases = { "AddPortal" },
    Description = "Add Portal",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "portal",
            Name = "Portal Name",
            Description = "Portal to add"
        },

        {
            Type = "portaltier",
            Name = "Portal Tier",
            Description = "Portal tier to add",
            Optional = true
        }
    }
}
