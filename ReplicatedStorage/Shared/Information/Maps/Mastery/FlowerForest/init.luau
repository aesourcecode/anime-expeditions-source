local Map = {}

Map.MapType = "Mastery"
Map.ProgressionIndex = 2
Map.Resistances = {
    Flame = -50,
    Hydro = 50
}
Map.Modifiers = {
    UpgradeCap = 27
}
Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Buddha (Blue)"
    },
    ["Basic 2"] = {
        ModelName = "Buddha (Green)"
    },
    ["Elite 1"] = {
        ModelName = "Lower Deity (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Khakkhara (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Oni (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Centipede (Boss)",
        DisplayName = "Centipede"
    },
    ["Boss 2"] = {
        ModelName = "Butterfly (Boss)",
        DisplayName = "Butterfly"
    },
    ["Boss 3"] = {
        ModelName = "Yellow Petal (Boss)",
        DisplayName = "Yellow Petal"
    },
    ["Boss 4"] = {
        ModelName = "Orange Petal (Boss)",
        DisplayName = "Orange Petal"
    },
    ["Boss 5"] = {
        ModelName = "Orange Flower (Boss)",
        DisplayName = "Purple Flower"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves).Waves

return Map
