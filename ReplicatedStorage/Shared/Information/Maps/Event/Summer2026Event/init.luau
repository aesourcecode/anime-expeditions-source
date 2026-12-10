local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InformationModule = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information")
local EventInfo = require(InformationModule:WaitForChild("Events"):WaitForChild("Summer2026Event"))

local Map = {}

Map.MapType = "Event"
Map.ProgressionIndex = 1

Map.PreviewInfo = {
    GamemodeDisplayName = EventInfo.DisplayName,
    GamemodeGradient = EventInfo.Gradient
}

Map.EnemyTypes = {
    ["Basic 1"] = { -- Fishmen (Kuroobi)
        ModelName = "Kuroobi",
        DisplayName = "Fishmen"
    },
    ["Elite 1"] = { -- Chew
        ModelName = "Grenadier",
        DisplayName = "Fishmen Grenadier"
    },
    ["Elite 2"] = { -- Ikalgo
        ModelName = "Ikalgo",
        DisplayName = "Octopus Gunner"
    },
    ["Elite 3"] = { -- Old Fisherman
        ModelName = "Fisherman",
        DisplayName = "Old Fisherman"
    },
    ["Boss 1"] = { -- Arlong
        ModelName = "Arlong",
        DisplayName = "Fishmen Boss"
    },
    ["Boss 2"] = { -- Sharkfang
        ModelName = "Harribel (Boss)",
        DisplayName = "Sharkfang"
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)
Map.HordeInterval = 20
Map.HordeWarnWaves = 5
Map.HordeWaves = require(script.HordeWaves)

Map.StormDurationWaves = 5
Map.StormWetInterval = 10
Map.StormWetDuration = 60

Map.TempestHordeWaves = require(script.TempestHordeWaves)
-- Map.Acts = {} Map.ActProgression = {}

-- for _, actModule in script:GetChildren() do local act = require(actModule)
-- Map.Acts[actModule.Name] = act if act.ProgressionIndex then
-- Map.ActProgression[act.ProgressionIndex] = actModule.Name end end

return Map
