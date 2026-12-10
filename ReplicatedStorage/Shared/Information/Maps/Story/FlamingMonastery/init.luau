local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 8

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Inferno"
    },
    ["Basic 2"] = {
        ModelName = "Inferno"
    },

    ["Elite 1"] = {
        ModelName = "Elite Cultist (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Elite Inferno (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Archer Cultist (Elite)"
    },

    ["Boss 1"] = {
        ModelName = "Traitor Cultist (Boss)"
    },
    ["Boss 2"] = {
        ModelName = "Saint Protector (Boss)"
    },
    ["Boss 3"] = {
        ModelName = "Scientist Cultist (Boss)"
    },
    ["Boss 4"] = {
        ModelName = "Demonic Inferno (Boss)"
    },
    ["Boss 5"] = {
        ModelName = "ShoEVO(Boss)",
        DisplayName = "Fallen Angel (Boss)"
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
