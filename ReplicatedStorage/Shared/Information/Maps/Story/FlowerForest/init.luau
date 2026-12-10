local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 2

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Buddha (Blue)"
    },
    ["Basic 2"] = {
        ModelName = "Buddha (Green)"
    },
    ["Elite 1"] = {
        ModelName = "Lower Deity (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Khakkhara (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Oni (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Centipede (Boss)",
        DisplayName = "Centipede"
    },
    ["Boss 2"] = {
        ModelName = "Butterfly (Boss)",
        DisplayName = "Butterfly"
    },
    ["Boss 3"] = {
        ModelName = "Yellow Petal (Boss)",
        DisplayName = "Yellow Petal"
    },
    ["Boss 4"] = {
        ModelName = "Orange Petal (Boss)",
        DisplayName = "Orange Petal"
    },
    ["Boss 5"] = {
        ModelName = "Orange Flower (Boss)",
        DisplayName = "Purple Flower"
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
