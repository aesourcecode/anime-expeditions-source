local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 3

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Toy"
    },
    ["Basic 2"] = {
        ModelName = "Marine",
        DisplayName = "Soldier"
    },
    ["Elite 1"] = {
        ModelName = "Senior Pink (Elite)",
        DisplayName = "Senior Magenta (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Bellamy (Elite)",
        DisplayName = "Bouncer (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Bastille (Elite)",
        DisplayName = "Sashimi (Elite)"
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
