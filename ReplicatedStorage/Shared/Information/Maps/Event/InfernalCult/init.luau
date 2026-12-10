local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InformationModule = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information")
local EventInfo = require(InformationModule:WaitForChild("Events"):WaitForChild("ShoQuestlineEvent"))

local Map = {}

Map.MapType = "Event"
Map.ProgressionIndex = 1

Map.PreviewInfo = {
    GamemodeDisplayName = EventInfo.DisplayName,
    GamemodeGradient = EventInfo.Gradient
}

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
        -- Mechanics = { InfernalMechanic = {}, },
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
