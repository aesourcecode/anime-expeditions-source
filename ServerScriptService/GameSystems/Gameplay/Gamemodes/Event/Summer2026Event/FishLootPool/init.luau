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

local RareFishLootPool = {
    SummerSharktoothConch = 2.5,
    Fish1 = 20,
    Fish2 = 22.5,
    Fish3 = 20,
    Fish4 = 15,
    Fish6 = 15,
    Fish5 = 5
}
module.Rare = {}
for item, chance in RareFishLootPool do
    table.insert(module.Rare, { Asset = item, Chance = chance, Amount = 1 })
end

-- Standard Equipment/Traits
module.Epic = {
    "ExpeditionTome",
    "EquipmentTome",
    "Senku"
}

-- Farms & Buffer Units
module.Legendary = {
    "Ichiraku",
    "HimmelTheHero",
    "Utahime",
    "Noelle"
}

-- Guaranteed Mythic Unit
module.Mythic = {
    "WaterMagicianEVO",
    "YamamotoEVO",
    "HarribelEVO",
    "SparkleEVO",
    "CrocodileEVO",
    "WeatherEVO",
    "GokuSS1EVO"
}

-- Guaranteed Secret Unit
module.Secret = {
    "SinbadEVO"
}

return module
