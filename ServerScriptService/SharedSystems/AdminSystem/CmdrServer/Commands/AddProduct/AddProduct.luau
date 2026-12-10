return {
    Name = "AddProduct",
    Aliases = { "AddProduct" },
    Description = "Add Product",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "product",
            Name = "Product Name"
        }
    }
}
