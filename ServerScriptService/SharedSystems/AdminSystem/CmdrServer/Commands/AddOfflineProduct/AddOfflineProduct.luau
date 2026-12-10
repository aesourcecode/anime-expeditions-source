return {
    Name = "AddOfflineProduct",
    Aliases = { "AddOfflineProduct" },
    Description = "Add Product To Offline UserId",
    Group = "Custom",
    Args = {
        {
            Type = "userId",
            Name = "UserId",
            Description = "Receiver User Id"
        },

        {
            Type = "product",
            Name = "Product Name"
        }
    }
}
