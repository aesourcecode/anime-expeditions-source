local Map = {}

Map.MapType = "Mastery"
Map.ProgressionIndex = 7
Map.Resistances = {
    Dark = -50,
    Flame = 50
}
Map.Modifiers = {
    Speedy = 31
}
Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "RedLakeGhoul",
        DisplayName = "Ghoul"
    },
    ["Basic 2"] = {
        ModelName = "RedLakeKnight",
        DisplayName = "Zombie Knight"
    },

    ["Elite 1"] = {
        ModelName = "Zodd",
        DisplayName = "Undying (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Zodd",
        DisplayName = "Undying (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Zodd",
        DisplayName = "Undying (Elite)"
    },

    ["Boss 1"] = {
        ModelName = "Blob",
        DisplayName = "Abomination (Boss)"
    },
    ["Boss 2"] = {
        ModelName = "InsectQueen",
        DisplayName = "Insect Queen (Boss)"
    },
    ["Boss 3"] = {
        ModelName = "GrandInquisitor",
        DisplayName = "Grand Inquisitor (Boss)"
    },
    ["Boss 4"] = {
        ModelName = "ArmoredDragon",
        DisplayName = "Armored Dragon (Boss)"
    },
    ["Boss 5"] = {
        ModelName = "Blob",
        DisplayName = "Abomination (Boss)"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves).Waves

return Map
