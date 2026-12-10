-- Winter's own enemies, with Hollow Desert's waves and bosses as placeholders until
-- Winter's are made
local Map = {}

Map.MapType = "WinterGamemode"
Map.ProgressionIndex = 1
Map.Difficulties = { "Normal" }
Map.PreviewInfo = {
    DisplayName = "Winter",
    GamemodeDisplayName = "Winter"
}

-- Models are in ServerStorage.Assets.Enemies.WinterGamemode. Iceman is the only elite so
-- far, so it fills every elite slot
Map.EnemyTypes = table.clone(require(script.Parent.Parent.Story.HuecoMundo).EnemyTypes)
Map.EnemyTypes["Basic 1"] = { ModelName = "Snowman" }
Map.EnemyTypes["Basic 2"] = { ModelName = "IceKnight", DisplayName = "Ice Knight" }
for _, elite in { "Elite 1", "Elite 2", "Elite 3" } do
    Map.EnemyTypes[elite] = { ModelName = "Iceman (Elite)", DisplayName = "Iceman" }
end
Map.Waves = require(script.Waves)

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
        ["Elite 1"] = 300,
        ["Elite 2"] = 400,
        ["Elite 3"] = 500,
        Boss = 1500
    }
}

return Map
