local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 7

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "RedLakeGhoul",
        DisplayName = "Ghoul"
    },
    ["Basic 2"] = {
        ModelName = "RedLakeKnight",
        DisplayName = "Zombie Knight"
    },

    ["Elite 1"] = {
        ModelName = "Zodd",
        DisplayName = "Undying (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Zodd",
        DisplayName = "Undying (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Zodd",
        DisplayName = "Undying (Elite)"
    },

    ["Boss 1"] = {
        ModelName = "Blob",
        DisplayName = "Abomination (Boss)"
    },
    ["Boss 2"] = {
        ModelName = "InsectQueen",
        DisplayName = "Insect Queen (Boss)"
    },
    ["Boss 3"] = {
        ModelName = "GrandInquisitor",
        DisplayName = "Grand Inquisitor (Boss)"
    },
    ["Boss 4"] = {
        ModelName = "ArmoredDragon",
        DisplayName = "Armored Dragon (Boss)"
    },
    ["Boss 5"] = {
        ModelName = "Blob",
        DisplayName = "Abomination (Boss)"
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
