local Map = {}

Map.MapType = "Mastery"
Map.ProgressionIndex = 1
Map.Resistances = {
    Dark = -50,
    Flame = 50
}
Map.Modifiers = {
    Shielded = 3
}
Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "School Curse"
    },
    ["Basic 2"] = {
        ModelName = "Fabric Curse"
    },
    ["Elite 1"] = {
        ModelName = "Insect Curse (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Pelican Curse (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "School Girl (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Titan Worm (Boss)",
        DisplayName = "Titan Worm"
    },
    ["Boss 2"] = {
        ModelName = "Mutant Parasite (Boss)",
        DisplayName = "Mutant Parasite"
    },
    ["Boss 3"] = {
        ModelName = "Centipede Curse (Boss)",
        DisplayName = "Centipede Curse"
    },
    ["Boss 4"] = {
        ModelName = "Rope Weaver (Boss)",
        DisplayName = "Rope Weaver"
    },
    ["Boss 5"] = {
        ModelName = "Cursed Summoner (Boss)",
        DisplayName = "Cursed Summoner"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves).Waves

return Map
