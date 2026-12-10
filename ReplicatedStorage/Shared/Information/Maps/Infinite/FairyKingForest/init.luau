local Map = {}

Map.MapType = "Infinite"
Map.ProgressionIndex = 4

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Gerheade",
        DisplayName = "Fairy"
    },
    ["Basic 2"] = {
        ModelName = "Knight"
    },
    ["Elite 1"] = {
        ModelName = "Copper Demon (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Grey Demon (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Red Demon (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Greyroad (Boss)",
        DisplayName = "Pacifism"
    },
    ["Boss 2"] = {
        ModelName = "Melascula (Boss)",
        DisplayName = "Faith"
    },
    ["Boss 3"] = {
        ModelName = "Monspeet (Boss)",
        DisplayName = "Reticence"
    },
    ["Boss 4"] = {
        ModelName = "Derieri (Boss)",
        DisplayName = "Purity"
    },
    ["Boss 5"] = {
        ModelName = "Zeldris (Boss)",
        DisplayName = "Piety"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
