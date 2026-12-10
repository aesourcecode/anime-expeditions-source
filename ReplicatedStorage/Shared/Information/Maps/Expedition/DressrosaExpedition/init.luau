local Map = {}

Map.MapType = "Expedition"
Map.ProgressionIndex = 3

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Toy"
    },
    ["Basic 2"] = {
        ModelName = "Marine",
        DisplayName = "Soldier"
    },
    ["Flying"] = {
        ModelName = "Toy (Flying)"
    },
    ["Elite 1"] = {
        ModelName = "Senior Pink (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Bellamy (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Bastille (Elite)"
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
    },
    ["Boss C1"] = {
        ModelName = "Doflamingo (Boss)",
        DisplayName = "String Demon",
        Speed = 1.8,
        AttackDamage = 50,
        AttackRate = 6,
        WalkAnimationName = "Walk",
        Mechanics = {
            ExpeditionDressrosaBoss = {}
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

Map.ResourceDrop = "ExpeditionMaterial3"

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
