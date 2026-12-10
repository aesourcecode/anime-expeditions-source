-- Soul Furnace map definition and enemy roster.
local Map = {}

Map.MapType = "SoulFurnace"
Map.ProgressionIndex = 3
Map.Difficulties = { "Hard" }
Map.PreviewInfo = {
    DisplayName = "Soul Furnace",
    GamemodeDisplayName = "Soul Furnace"
}
Map.FinalBossType = "Boss Final"
Map.EnemyTypes = {
    ["Basic 1"] = { ModelName = "HalloweenGhost", DisplayName = "Ghost" },
    ["Basic 2"] = { ModelName = "HalloweenGhoul", DisplayName = "Ghoul" },
    ["Basic 3"] = { ModelName = "RabbitMonster", DisplayName = "Rabbit Monster" },
    ["Elite 1"] = { ModelName = "HalloweenDemon", DisplayName = "Demon (Elite)" },
    ["Elite 2"] = { ModelName = "HalloweenDemon", DisplayName = "Demon (Elite)" },
    ["Elite 3"] = { ModelName = "HalloweenDemon", DisplayName = "Demon (Elite)" },
    Miniboss = { ModelName = "HalloweenDemon", DisplayName = "Demon (Boss)" },
    Boss = { ModelName = "SpiderShark", DisplayName = "Shark (Boss)", HealthBarOffset = 9.5 },
    ["Boss Final"] = { ModelName = "HallowsEve", DisplayName = "Hallows Eve (Boss)" }
}

Map.Waves = require(script.Waves)

-- Constructor fallback while sheet data loads. The adapter prefers the current Dressrosa
-- Infinite profile, or a dedicated SoulFurnace sheet entry if present.
Map.Scaling = {
    Map = { 1, 0 },
    Act = { 1, 0, 1, 1 },
    Difficulty = { 1 },
    Multiplayer = { 0.5, 0.5 },
    WaveJump = { 1, 0, 10 },
    WaveScaling = { 1, 0.1, 1.5 },
    BaseHealth = {
        ["Basic 1"] = 100,
        ["Basic 2"] = 150,
        ["Basic 3"] = 150,
        ["Elite 1"] = 300,
        ["Elite 2"] = 400,
        ["Elite 3"] = 500,
        Miniboss = 750,
        Boss = 1500
    }
}

return Map
