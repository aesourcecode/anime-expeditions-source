local Map = {}

Map.DisplayName = "Flower Forest"
Map.MapType = "Story"
Map.ProgressionIndex = 1
Map.PreviewImage = "rbxassetid://121488207407066"
Map.PreviewArt = "rbxassetid://92328687304304"

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Toy"
    },
    ["Basic 2"] = {
        ModelName = "Marine"
    },
    ["Elite 1"] = {
        ModelName = "Senior Pink (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Bellamy (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Bastille (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Vergo (Boss)",
        DisplayName = "Heart Officer"
    },
    ["Boss 2"] = {
        ModelName = "Trebol (Boss)",
        DisplayName = "Club Officer"
    },
    ["Boss 3"] = {
        ModelName = "Diamante (Boss)",
        DisplayName = "Diamond Officer"
    },
    ["Boss 4"] = {
        ModelName = "Pica (Boss)",
        DisplayName = "Spade Officer"
    },
    ["Boss 5"] = {
        ModelName = "Doflamingo (Boss)",
        DisplayName = "String Demon"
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
