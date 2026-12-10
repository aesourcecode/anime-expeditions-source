local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InformationModule = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information")
local EventInfo = require(InformationModule:WaitForChild("Events"):WaitForChild("KaijuEvent"))

local Map = {}

Map.MapType = "Event"
Map.ProgressionIndex = 1

Map.PreviewInfo = {
    GamemodeDisplayName = EventInfo.DisplayName,
    GamemodeGradient = EventInfo.Gradient
}

-- Custom event enemy rigs staged in ToDispatch.Update3.5Assets.Enemies
Map.EnemyTypes = {
    -- Kaiju (path 1)
    ["Basic 1"] = {
        ModelName = "KaijuEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Monster"
    },
    ["Elite 1"] = {
        ModelName = "KaijuEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Armored Monster"
    },
    ["Boss 1"] = {
        ModelName = "KaijuEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Monster Commander"
    },

    -- Homunculi (path 2)
    ["Basic 2"] = {
        ModelName = "KaijuHomunculusEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Chimera"
    },
    ["Elite 2"] = {
        ModelName = "KaijuHomunculusEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Elite Chimera"
    },
    ["Boss 2"] = {
        ModelName = "KaijuHomunculusEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Chimera Commander"
    },

    -- Merged (spawned by the clash, not by waves)
    ["Elite 3"] = {
        ModelName = "KaijuMergedEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Merged Monster"
    },
    ["Boss 3"] = {
        ModelName = "KaijuMergedEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Merged Boss"
    },

    -- Jealousy (spawned separately after the imitation escapes)
    ["Boss 4"] = {
        ModelName = "KaijuEnvyEnemy",
        DeadEffect = "EmitRock",
        DisplayName = "Jealousy"
    }
}

-- These enemies spawn from event mechanics rather than the wave schedule.
Map.PreviewEnemyTypes = { "Elite 3", "Boss 3", "Boss 4" }

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
