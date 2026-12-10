return {
    ExpeditionShop1 = {
        Name = "Expedition Shop I",
        Currency = "ExpeditionCoin",
        Unit = "FrierenEVO",
        RestockTime = 10, -- Different function drives this, see ExpeditionShop.GetShopRestockTime

        -- MinUpgrade = the building tier, you can overwrite a shop item for a tier using
        -- this
        Items = {
            -- Tier 0 (Global)
            { Asset = "Gem", Amount = 50, Price = 100, Stock = 250, MinUpgrade = 0 },
            { Asset = "Gold", Amount = 50, Price = 50, Stock = 500, MinUpgrade = 0 },
            { Asset = "StatLock", Amount = 1, Price = 100, Stock = 15, MinUpgrade = 0 },
            { Asset = "StatReroll", Amount = 1, Price = 100, Stock = 15, MinUpgrade = 0 },
            { Asset = "TraitReroll", Amount = 1, Price = 250, Stock = 15, MinUpgrade = 0 },

            -- Tier 2 (10% Cost Reduction)
            { Asset = "Gem", Amount = 50, Price = 90, Stock = 250, MinUpgrade = 2 },
            { Asset = "Gold", Amount = 50, Price = 45, Stock = 500, MinUpgrade = 2 },
            { Asset = "StatLock", Amount = 1, Price = 90, Stock = 15, MinUpgrade = 2 },
            { Asset = "StatReroll", Amount = 1, Price = 90, Stock = 15, MinUpgrade = 2 },
            { Asset = "TraitReroll", Amount = 1, Price = 225, Stock = 15, MinUpgrade = 2 },

            -- Tier 3 (20% Cost Reduction)
            { Asset = "Gem", Amount = 50, Price = 80, Stock = 250, MinUpgrade = 3 },
            { Asset = "Gold", Amount = 50, Price = 40, Stock = 500, MinUpgrade = 3 },
            { Asset = "StatLock", Amount = 1, Price = 80, Stock = 15, MinUpgrade = 3 },
            { Asset = "StatReroll", Amount = 1, Price = 80, Stock = 15, MinUpgrade = 3 },
            { Asset = "TraitReroll", Amount = 1, Price = 200, Stock = 15, MinUpgrade = 3 },
            { Asset = "Kunai", Amount = 1, Price = 250, Stock = 1, MinUpgrade = 3, IsRandomEquipment = true },
            { Asset = "EquipmentReroll", Amount = 1, Price = 250, Stock = 5, MinUpgrade = 3 },
            { Asset = "EquipmentLock", Amount = 1, Price = 250, Stock = 5, MinUpgrade = 3 },
            { Asset = "FuturisticPayload", Currency = "Gold", Amount = 1, Price = 5000000, Stock = 1, MinUpgrade = 3 }

            -- Add Support for 1-time Rewards { Asset = "Skin/Mount/Emote", Amount = 1,
            -- Price = 5000, Stock = 1, MinUpgrade = 4 },
        }
    }
}
