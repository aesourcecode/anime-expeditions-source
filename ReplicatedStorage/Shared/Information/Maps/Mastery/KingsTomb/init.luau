local Map = {}

Map.MapType = "Mastery"
Map.ProgressionIndex = 5
Map.Resistances = {
    Storm = -50,
    Terra = 50
}
Map.Modifiers = {
    BossWaves = true
}
Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Resurrected Knight"
    },
    ["Basic 2"] = {
        ModelName = "Gargoyles"
    },
    ["Elite 1"] = {
        ModelName = "Thread Demon (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Imitation Demon (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Ice Mage Clone (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Qual (Boss)",
        DisplayName = "Corrupt Elder"
    },
    ["Boss 2"] = {
        ModelName = "Lugner (Boss)",
        DisplayName = "Demon Prince"
    },
    ["Boss 3"] = {
        ModelName = "Aura (Boss)",
        DisplayName = "Demon of Obedience"
    },
    ["Boss 4"] = {
        ModelName = "Sense Clone (Boss)",
        DisplayName = "Proctor Clone"
    },
    ["Boss 5"] = {
        ModelName = "Frieren Clone (Boss)",
        DisplayName = "Elf Mage Clone"
    },
    ["Boss 6"] = {
        ModelName = "The Spigel (Boss)",
        DisplayName = "Mirror Demon"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves).Waves

return Map
