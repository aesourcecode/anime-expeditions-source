local Map = {}

Map.MapType = "Infinite"
-- Map.ProgressionIndex = 1

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Soul Reaper"
    },
    ["Basic 2"] = {
        ModelName = "Soul Footsoldier"
    },
    ["Elite 1"] = {
        ModelName = "Furyblade (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Tosen (Boss)",
        DisplayName = "Silver Justice"
    },
    ["Elite 3"] = {
        ModelName = "Crimson Fang (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Glam Reaper (Boss)"
    },
    ["Boss 2"] = {
        ModelName = "Gin (Boss)",
        DisplayName = "Silver Serpent"
    },
    ["Boss 3"] = {
        ModelName = "Kenpachi (Boss)",
        DisplayName = "Berserker"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
