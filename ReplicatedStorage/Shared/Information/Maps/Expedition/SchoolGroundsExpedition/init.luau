local Map = {}

Map.MapType = "Expedition"
Map.ProgressionIndex = 1

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "School Curse"
    },
    ["Basic 2"] = {
        ModelName = "Fabric Curse"
    },
    ["Flying"] = {
        ModelName = "School Curse (Flying)"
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
    },
    ["Boss C1"] = {
        ModelName = "Cursed Summoner (Boss)",
        DisplayName = "Cursed Summoner",
        Speed = 1.8,
        AttackDamage = 50,
        AttackRate = 6,
        WalkAnimationName = "Walk",
        Mechanics = {
            ExpeditionGetoPhase1 = {},
            ExpeditionGetoPhase2 = {}
        }
    },
    ["Summon 1"] = {
        ModelName = "Insect Curse (Elite)",
        Modifiers = { "Cage" }
    },
    ["Summon 2"] = {
        ModelName = "Pelican Curse (Elite)",
        Modifiers = { "Fear" }
    },
    ["Summon 3"] = {
        ModelName = "School Girl (Elite)",
        Modifiers = { "Warlock" }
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

Map.ResourceDrop = "ExpeditionMaterial1"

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
