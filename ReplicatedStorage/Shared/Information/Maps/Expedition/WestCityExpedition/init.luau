local Map = {}

Map.MapType = "Expedition"
Map.ProgressionIndex = 4

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Red Ribbon Grunt",
        DisplayName = "Scarlet Soldier"
    },
    ["Basic 2"] = {
        ModelName = "CellJr",
        DisplayName = "Bioinsect Jr"
    },
    ["Flying"] = {
        ModelName = "Bioinsect Jr (Flying)"
    },
    ["Elite 1"] = {
        ModelName = "Android 16",
        DisplayName = "Mecha 16 (Elite)"
    },
    ["Elite 2"] = {
        ModelName = "Android 17",
        DisplayName = "Mecha 17 (Elite)"
    },
    ["Elite 3"] = {
        ModelName = "Android 18",
        DisplayName = "Mecha 18 (Elite)"
    },
    ["Boss 1"] = {
        ModelName = "Android 19",
        DisplayName = "Mecha 19"
    },
    ["Boss 2"] = {
        ModelName = "Android 21",
        DisplayName = "Mecha 21"
    },

    ["Boss 3"] = {
        ModelName = "Cell1",
        DisplayName = "Bioinsect (Imperfect)"
    },
    ["Boss 4"] = {
        ModelName = "Cell2",
        DisplayName = "Bioinsect (Semi Perfect)"
    },
    ["Boss 5"] = {
        ModelName = "Cell3",
        DisplayName = "Bioinsect (Perfect)"
    },

    ["Boss C1"] = {
        ModelName = "Cell3",
        DisplayName = "Bioinsect (Perfect)",
        Speed = 1.8,
        AttackDamage = 50,
        AttackRate = 8,
        WalkAnimationName = "Walk",
        Mechanics = {
            ExpeditionCellBoss = {}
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

Map.ResourceDrop = "ExpeditionMaterial4"

Map.NPCLocations = {
    -- NPCLocation1 = { Name = "Bounty Hunter", Unit = "Zoro", CFrame = CFrame.new(),
    -- ExtraData = { Source = "Expeditions", SectionName = "Checkpoint", PartName =
    -- "NPCLocation1", }, Animation = "NPCSitting1", }, NPCLocation2 = { Name = "Soul
    -- Reaper", Unit = "Ichigo", CFrame = CFrame.new(), ExtraData = { Source =
    -- "Expeditions", SectionName = "Checkpoint", PartName = "NPCLocation2", }, Animation =
    -- "NPCSitting1", },
}

-- Map.Difficulties = {"Easy", "Normal", "Hard"}

Map.Waves = require(script.Waves)
Map.DefenseWaves = require(script.Defense)
Map.EliteWaves = require(script.Elite)
Map.BossWaves = require(script.Boss)

return Map
