local Map = {}

Map.MapType = "Portal"

Map.EnemyTypes = {
    ["Basic 1"] = { -- Fishmen (Kuroobi)
        ModelName = "Kuroobi",
        DisplayName = "Fishmen"
    },
    ["Basic 2"] = { -- Fishmen (Kuroobi)
        ModelName = "Kuroobi",
        DisplayName = "Fishmen"
    },

    ["Elite 1"] = { -- Chew
        ModelName = "Grenadier",
        DisplayName = "Fishmen Grenadier"
    },
    ["Elite 2"] = { -- Ikalgo
        ModelName = "Ikalgo",
        DisplayName = "Octopus Gunner"
    },
    ["Elite 3"] = { -- Old Fisherman
        ModelName = "Fisherman",
        DisplayName = "Old Fisherman"
    },

    ["Boss 1"] = { -- Arlong
        ModelName = "EnelBoss",
        DisplayName = "Lightning God"
    },
    ["Boss 2"] = { --
        ModelName = "EnelBoss",
        DisplayName = "Lightning God"
    },
    ["Boss 3"] = { -- Sharkfang
        ModelName = "EnelBoss",
        DisplayName = "Lightning God"
    },
    ["Boss 4"] = { -- Sharkfang
        ModelName = "EnelBoss",
        DisplayName = "Lightning God"
    },
    ["Boss 5"] = { -- Sharkfang
        ModelName = "EnelBoss",
        DisplayName = "Lightning God"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
