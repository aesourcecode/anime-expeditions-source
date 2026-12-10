return {
    Name = "RiftSendUnit",
    Aliases = {},
    Description = "Sends one of your placed units into a rift gate.",
    Group = "Custom",
    Args = {
        {
            Type = "integer",
            Name = "PathIndex"
        },
        {
            Type = "string",
            Name = "UnitName"
        }
    }
}
