local Map = {}

Map.MapType = "Story"
Map.ProgressionIndex = 9

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Hollow"
    },
    ["Basic 2"] = {
        ModelName = "Gillian",
        DisplayName = "Hollow Giant"
    },
    ["Elite 1"] = {
        ModelName = "Adjuchas (Elite)",
        DisplayName = "Hollow Beast"
    },
    ["Elite 2"] = {
        ModelName = "Vasto Lorde (Elite)",
        DisplayName = "Hollow Lord"
    },
    ["Elite 3"] = {
        ModelName = "Arrancar (Elite)",
        DisplayName = "Masked Warrior"
    },
    ["Boss 1"] = {
        ModelName = "Ulquiorra (Boss)",
        DisplayName = "Black Heart"
    },
    ["Boss 2"] = {
        ModelName = "Harribel (Boss)",
        DisplayName = "Sharkfang"
    },
    ["Boss 3"] = {
        ModelName = "Starrk (Boss)",
        DisplayName = "Wolf"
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
