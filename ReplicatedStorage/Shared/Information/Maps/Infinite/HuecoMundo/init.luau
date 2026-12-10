local Map = {}

Map.MapType = "Infinite"
Map.ProgressionIndex = 9

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Hollow"
    },
    ["Basic 2"] = {
        ModelName = "Gillian",
        DisplayName = "Hollow Giant"
    },
    ["Elite 1"] = {
        ModelName = "Adjuchas (Elite)",
        DisplayName = "Hollow Beast"
    },
    ["Elite 2"] = {
        ModelName = "Vasto Lorde (Elite)",
        DisplayName = "Hollow Lord"
    },
    ["Elite 3"] = {
        ModelName = "Arrancar (Elite)",
        DisplayName = "Masked Warrior"
    },
    ["Boss 1"] = {
        ModelName = "Ulquiorra (Boss)",
        DisplayName = "Black Heart"
    },
    ["Boss 2"] = {
        ModelName = "Starrk (Boss)",
        DisplayName = "Wolf"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
