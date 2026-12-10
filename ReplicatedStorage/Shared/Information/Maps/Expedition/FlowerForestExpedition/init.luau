local Map = {}

Map.MapType = "Expedition"
Map.ProgressionIndex = 2

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Buddha (Blue)"
    },
    ["Basic 2"] = {
        ModelName = "Buddha (Green)"
    },
    ["Flying"] = {
        ModelName = "Buddha (Flying)"
    },
    ["Elite 1"] = {
        ModelName = "Lower Deity (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Khakkhara (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Oni (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Centipede (Boss)",
        DisplayName = "Centipede"
    },
    ["Boss 2"] = {
        ModelName = "Butterfly (Boss)",
        DisplayName = "Butterfly"
    },
    ["Boss 3"] = {
        ModelName = "Yellow Petal (Boss)",
        DisplayName = "Yellow Petal"
    },
    ["Boss 4"] = {
        ModelName = "Orange Petal (Boss)",
        DisplayName = "Orange Petal"
    },
    ["Boss 5"] = {
        ModelName = "Orange Flower (Boss)",
        DisplayName = "Purple Flower"
    },
    ["Boss C1"] = {
        ModelName = "Orange Flower (Boss)",
        DisplayName = "Purple Flower",
        AttackDamage = 100,
        AttackRate = 10,
        Mechanics = {
            ExpeditionFlowerBoss = {}
        }
    }
}

Map.CheckpointPresets = {
    Default = {
        RandomSpeed = NumberRange.new(1.7, 2.1),
        WalkAnimationName = "Run",
        DeadEffect = "Emit",
        Scale = 1
    },
    Defense = {}
}

Map.ResourceDrop = "ExpeditionMaterial2"

Map.NPCLocations = {
    NPCLocation1 = {
        Name = "Bounty Hunter",
        Unit = "Zoro",
        CFrame = CFrame.new(),
        ExtraData = {
            Source = "Expeditions",
            SectionName = "Checkpoint",
            PartName = "NPCLocation1"
        },
        Animation = "NPCSitting1"
    },
    NPCLocation2 = {
        Name = "Soul Reaper",
        Unit = "Ichigo",
        CFrame = CFrame.new(),
        ExtraData = {
            Source = "Expeditions",
            SectionName = "Checkpoint",
            PartName = "NPCLocation2"
        },
        Animation = "NPCSitting1"
    }
}

-- Map.Difficulties = {"Easy", "Normal", "Hard"}

Map.Waves = require(script.Waves)
Map.DefenseWaves = require(script.Defense)
Map.EliteWaves = require(script.Elite)
Map.BossWaves = require(script.Boss)

return Map
