local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 1

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "School Curse"
    },
    ["Basic 2"] = {
        ModelName = "Fabric Curse"
    },
    ["Elite 1"] = {
        ModelName = "Insect Curse (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Pelican Curse (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "School Girl (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Titan Worm (Boss)",
        DisplayName = "Titan Worm"
    },
    ["Boss 2"] = {
        ModelName = "Mutant Parasite (Boss)",
        DisplayName = "Mutant Parasite"
    },
    ["Boss 3"] = {
        ModelName = "Centipede Curse (Boss)",
        DisplayName = "Centipede Curse"
    },
    ["Boss 4"] = {
        ModelName = "Rope Weaver (Boss)",
        DisplayName = "Rope Weaver"
    },
    ["Boss 5"] = {
        ModelName = "Cursed Summoner (Boss)",
        DisplayName = "Cursed Summoner"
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
