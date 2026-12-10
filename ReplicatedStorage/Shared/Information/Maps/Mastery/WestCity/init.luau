local Map = {}

Map.MapType = "Mastery"
Map.ProgressionIndex = 6
Map.Resistances = {
    Terra = -50,
    Dark = 50
}
Map.Modifiers = {
    ShortRange = -27
}
Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Red Ribbon Grunt",
        DisplayName = "Scarlet Soldier"
    },
    ["Basic 2"] = {
        ModelName = "CellJr",
        DisplayName = "Bioinsect Jr"
    },
    ["Elite 1"] = {
        ModelName = "Android 16",
        DisplayName = "Mecha 16 (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Android 17",
        DisplayName = "Mecha 17 (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Android 18",
        DisplayName = "Mecha 18 (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Android 19",
        DisplayName = "Mecha 19"
    },
    ["Boss 2"] = {
        ModelName = "Android 21",
        DisplayName = "Mecha 21"
    },

    ["Boss 3"] = {
        ModelName = "Cell1",
        DisplayName = "Bioinsect (Imperfect)"
    },
    ["Boss 4"] = {
        ModelName = "Cell2",
        DisplayName = "Bioinsect (Semi Perfect)"
    },
    ["Boss 5"] = {
        ModelName = "Cell3",
        DisplayName = "Bioinsect (Perfect)"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves).Waves

return Map
