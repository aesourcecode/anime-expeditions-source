local module = {}

module.TraitChances = {
    Unbound = 2.5,
    Primordial = 7.5,
    Forsaken = 10,
    Draconic = 12.5,
    Investor = 15,
    Bolt = 17.5,
    ["Limit Breaker"] = 17.5,
    Optics = 17.5
}

-- Normal Fish (Just Sand-Dollars)
module.Rare = {
    "Fish1",
    "Fish2",
    "Fish3",
    "Fish5",
    "Fish7"
}

-- Rare Fish
module.Epic = {
    { Asset = "Fish4", Amount = 1, Chance = 20 },
    { Asset = "Fish6", Amount = 1, Chance = 80 }
}

-- Equipment Tomes
module.Legendary = {
    "EquipmentTome"
}

-- Trait Tomes
module.Mythic = {
    "ExpeditionTome"
}

-- Rare Items
module.Secret = {
    { Asset = "SummerSharktoothConch", Amount = 1, Chance = 90 },
    { Asset = "SinbadFragment", Amount = 1, Chance = 10 }
}

return module
