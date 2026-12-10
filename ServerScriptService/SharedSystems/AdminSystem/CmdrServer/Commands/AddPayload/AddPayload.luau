return {
    Name = "AddPayload",
    Aliases = { "AddPayload" },
    Description = "Add Payload",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "payload",
            Name = "Payload Name"
        }
    }
}
