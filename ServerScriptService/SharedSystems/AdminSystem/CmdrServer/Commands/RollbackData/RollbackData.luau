return {
    Name = "RollbackData",
    Aliases = { "RollbackData" },
    Description = "Rollback Data",
    Group = "Custom",
    Args = {
        {
            Type = "userId",
            Name = "userId",
            Description = "UserId of the player to roll back"
        },
        {
            Type = "string",
            Name = "beforeDate",
            Description = "UTC date, format: YYYY-MM-DD"
        }
    }
}
