local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 6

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

Map.Difficulties = { "Normal", "Hard" }

Map.Acts = {}
Map.ActProgression = {}

for _, actModule in script:GetChildren() do
    local act = require(actModule)
    Map.Acts[actModule.Name] = act
    if act.ProgressionIndex then
        Map.ActProgression[act.ProgressionIndex] = actModule.Name
    end
end

return Map
