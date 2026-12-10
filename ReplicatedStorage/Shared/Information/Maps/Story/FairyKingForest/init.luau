local Map = {}

Map.MapType = "Story"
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
