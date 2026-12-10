local shops = {
    ExpeditionShop = {
        Shop = {
            Name = "Expedition Shop",
            Currency = "Gem",
            Unit = "Sabo",
            RestockTime = 10,

            Items = {
                {
                    Name = "Gem",
                    Amount = 10,
                    Price = 10,
                    Stock = 10,
                    Discount = 5
                },
                {
                    Name = "Gem",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "Kunai",
                    Price = 200,
                    Stock = 1
                }
            }
        }
    }
}

shops.EventShop = shops.ExpeditionShop
shops.ExpeditionShop.EventCoin = shops.ExpeditionShop.Shop
return shops
