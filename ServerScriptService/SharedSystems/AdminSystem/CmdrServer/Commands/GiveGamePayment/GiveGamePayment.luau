return {
    Name = "GiveGamePayment",
    Aliases = { "GiveGamePayment" },
    Description = "Give Game Payment to Offline/Online UserId",
    Group = "Custom",
    Args = {
        {
            Type = "userId",
            Name = "UserId",
            Description = "Receiver User Id"
        },

        {
            Type = "gamePayment",
            Name = "Payment Name"
        }
    }
}
