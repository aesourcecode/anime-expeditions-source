local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Gradients = require(ReplicatedStorage.FusionPackage.Colors.Gradients)

local Map = {}

Map.MapType = "BossRush"
Map.ProgressionIndex = 1

Map.PreviewInfo = {
    GamemodeGradient = Gradients.Quests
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
    },
    ["Boss 6"] = {
        DisplayName = "Crimson Captain",
        ModelName = "BenimaruEVO(Boss)"
    },

    ["Boss C1"] = {}
}

Map.AssetBuffs = {
    FireForceCategory = {
        {
            Stat = "Damage",
            Value = 0.5,
            MaxValue = 1.00,
            Type = "Multiply",
            Unit = true
        },
        {
            Stat = "Asset_BeniBossRushTokenAmount",
            Value = 0.25,
            MaxValue = 1.00,
            Type = "Multiply"
        }
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
