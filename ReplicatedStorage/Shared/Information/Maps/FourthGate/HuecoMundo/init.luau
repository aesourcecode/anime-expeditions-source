local Map = {}

Map.MapType = "FourthGate"
Map.ProgressionIndex = 1
-- Damage taken = 1 - value/100: Terra/Gale x2, Dark/Flame x0.5
Map.Resistances = {
    Terra = -100,
    Gale = -100,
    Dark = 50,
    Flame = 50
}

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
        ModelName = "Ulquiorra Transformed (Boss)",
        DisplayName = "Black Heart (Revived)"
    },
    ["Boss 3"] = {
        ModelName = "Ulquiorra Shiny Transformed (Boss)",
        DisplayName = "Shiny Black Heart (Revived)"
    }
}

Map.Difficulties = { "Hard" }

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
